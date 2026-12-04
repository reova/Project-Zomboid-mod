package cn.zbcn.agent;

import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

/**
 * Minimal, dependency-free bytecode editor for the two stack-neutral hooks of
 * ZombieBuddyCN:
 *
 * <ol>
 *   <li><b>Swing subprocess agent</b>: right after
 *       {@code new ProcessBuilder(...)} is stored, insert
 *       {@code aload pb; invokestatic ChildProcess.attachLocalizer(ProcessBuilder)V}
 *       so the approval subprocess runs with our signed JAR attached.</li>
 *   <li><b>ImGui CJK font</b>: right before {@code fontConfig.destroy()} inside
 *       {@code configureImguiStyle}, insert
 *       {@code aload fontConfig; invokestatic CnFonts.install(ImFontConfig)V}.</li>
 * </ol>
 *
 * All edits are stack-neutral; exception tables, stack map frames, line
 * numbers and local-variable tables are adjusted so the class verifies. The
 * constant pool is only ever appended to (never reordered), so all existing
 * indices stay valid.
 */
public final class CodePatcher {

    private static final byte[] CHILD_AGENT_OWNER = "cn/zbcn/agent/ChildProcess".getBytes(java.nio.charset.StandardCharsets.UTF_8);
    private static final byte[] CHILD_AGENT_METHOD = "attachLocalizer".getBytes(java.nio.charset.StandardCharsets.UTF_8);
    private static final byte[] CHILD_AGENT_DESC = "(Ljava/lang/ProcessBuilder;)V".getBytes(java.nio.charset.StandardCharsets.UTF_8);
    private static final byte[] FONT_OWNER = "cn/zbcn/agent/CnFonts".getBytes(java.nio.charset.StandardCharsets.UTF_8);
    private static final byte[] FONT_METHOD = "install".getBytes(java.nio.charset.StandardCharsets.UTF_8);
    private static final byte[] FONT_DESC = "(Limgui/ImFontConfig;)V".getBytes(java.nio.charset.StandardCharsets.UTF_8);

    private CodePatcher() {}

    /**
     * Applies the hooks where applicable. Returns patched bytes, or
     * {@code null} when nothing matched (caller keeps the original).
     */
    public static byte[] patch(byte[] classBytes) {
        if (classBytes == null || classBytes.length < 10) {
            return null;
        }
        byte[] out = classBytes;
        try {
            Edit e = findEdit(out);
            while (e != null) {
                byte[] next = applyEdit(out, e);
                if (next == out) {
                    break;
                }
                out = next;
                e = findEdit(out);
            }
        } catch (Throwable t) {
            return null; // safe degradation
        }
        return Arrays.equals(out, classBytes) ? null : out;
    }

    /** Method names+descriptors of a class (for structure-preservation tests). */
    public static Set<String> methodNames(byte[] classBytes) {
        Set<String> out = new LinkedHashSet<>();
        try {
            Pool pool = Pool.parse(classBytes);
            int pos = afterInterfaces(classBytes, pool);
            int fieldCount = u2(classBytes, pos);
            pos += 2;
            for (int i = 0; i < fieldCount; i++) {
                pos += 6;
                int attrs = u2(classBytes, pos);
                pos += 2;
                for (int a = 0; a < attrs; a++) {
                    pos += 6 + i4(classBytes, pos + 2);
                }
            }
            int methodCount = u2(classBytes, pos);
            pos += 2;
            for (int i = 0; i < methodCount; i++) {
                out.add(pool.utf8(u2(classBytes, pos + 2)) + pool.utf8(u2(classBytes, pos + 4)));
                pos += 6;
                int attrs = u2(classBytes, pos);
                pos += 2;
                for (int a = 0; a < attrs; a++) {
                    pos += 6 + i4(classBytes, pos + 2);
                }
            }
        } catch (Throwable ignored) {
            // diagnostics helper
        }
        return out;
    }

    /** Ordered "owner.name" list of every method call in the class (for tests). */
    public static List<String> callOwners(byte[] classBytes) {
        List<String> out = new ArrayList<>();
        try {
            List<byte[]> codes = collectCodes(classBytes);
            for (byte[] code : codes) {
                int p = 0;
                while (p < code.length) {
                    int op = code[p] & 0xFF;
                    int len = instructionLength(code, p);
                    if (len <= 0) {
                        break;
                    }
                    if (op >= 0xB6 && op <= 0xB8) {
                        Pool pool = Pool.parse(classBytes);
                        String owner = pool.methodRefOwner(u2(code, p + 1));
                        String name = pool.methodRefName(u2(code, p + 1));
                        if (owner != null) {
                            out.add(owner + "." + name);
                        }
                    }
                    p += len;
                }
            }
        } catch (Throwable ignored) {
            // diagnostics helper
        }
        return out;
    }

    // ------------------------------------------------------------------
    // Discovery
    // ------------------------------------------------------------------

    private static Edit findEdit(byte[] classBytes) {
        Pool pool = Pool.parse(classBytes);
        List<byte[]> codes = collectCodes(classBytes);
        if (!codeContainsCall(codes, pool, CHILD_AGENT_OWNER, CHILD_AGENT_METHOD, CHILD_AGENT_DESC)) {
            Edit pb = findProcessBuilderEdit(pool, codes);
            if (pb != null) {
                return pb;
            }
        }
        if (!codeContainsCall(codes, pool, FONT_OWNER, FONT_METHOD, FONT_DESC)) {
            Edit f = findFontEdit(pool, codes);
            if (f != null) {
                return f;
            }
        }
        return null;
    }

    private static boolean codeContainsCall(
            List<byte[]> codes, Pool pool, byte[] ownerBytes, byte[] methodBytes, byte[] descBytes) {
        int index = pool.methodRefIndex(
                new String(ownerBytes, java.nio.charset.StandardCharsets.UTF_8),
                new String(methodBytes, java.nio.charset.StandardCharsets.UTF_8),
                new String(descBytes, java.nio.charset.StandardCharsets.UTF_8));
        if (index < 0) {
            return false;
        }
        for (byte[] code : codes) {
            int p = 0;
            while (p < code.length) {
                int op = code[p] & 0xFF;
                if (op == 0xB8 && u2(code, p + 1) == index) {
                    return true;
                }
                int len = instructionLength(code, p);
                if (len <= 0) {
                    return false;
                }
                p += len;
            }
        }
        return false;
    }

    private static Edit findProcessBuilderEdit(Pool pool, List<byte[]> codes) {
        int ctorIndex = pool.methodRefIndex("java/lang/ProcessBuilder", "<init>", "([Ljava/lang/String;)V");
        if (ctorIndex < 0) {
            return null;
        }
        PoolAppender appender = new PoolAppender(pool.count);
        int attachIndex = appender.appendMethodRef(CHILD_AGENT_OWNER, CHILD_AGENT_METHOD, CHILD_AGENT_DESC);
        for (byte[] code : codes) {
            int p = 0;
            while (p < code.length) {
                int op = code[p] & 0xFF;
                if (op == 0xB7 && u2(code, p + 1) == ctorIndex) {
                    int q = p + 3;
                    if (q >= code.length) {
                        return null;
                    }
                    int storeOp = code[q] & 0xFF;
                    int var;
                    int storeLen;
                    if (storeOp == 0x3A) {
                        var = code[q + 1] & 0xFF;
                        storeLen = 2;
                    } else if (storeOp >= 0x4B && storeOp <= 0x4E) {
                        var = storeOp - 0x4B;
                        storeLen = 1;
                    } else {
                        return null;
                    }
                    if (var > 255) {
                        return null;
                    }
                    byte[] insert = new byte[] {
                            (byte) 0x19, (byte) var,
                            (byte) 0xB8, (byte) (attachIndex >>> 8), (byte) attachIndex
                    };
                    return new Edit(code, q + storeLen, insert, appender);
                }
                int len = instructionLength(code, p);
                if (len <= 0) {
                    return null;
                }
                p += len;
            }
        }
        return null;
    }

    private static Edit findFontEdit(Pool pool, List<byte[]> codes) {
        int destroyIndex = pool.methodRefIndex("imgui/ImFontConfig", "destroy", "()V");
        if (destroyIndex < 0) {
            return null;
        }
        PoolAppender appender = new PoolAppender(pool.count);
        int installIndex = appender.appendMethodRef(FONT_OWNER, FONT_METHOD, FONT_DESC);
        for (byte[] code : codes) {
            int p = 0;
            while (p < code.length) {
                int op = code[p] & 0xFF;
                if (op == 0xB6 && u2(code, p + 1) == destroyIndex) {
                    int var = lastAloadVar(code, p);
                    if (var < 0 || var > 255) {
                        return null;
                    }
                    byte[] insert = new byte[] {
                            (byte) 0x19, (byte) var,
                            (byte) 0xB8, (byte) (installIndex >>> 8), (byte) installIndex
                    };
                    return new Edit(code, p, insert, appender);
                }
                int len = instructionLength(code, p);
                if (len <= 0) {
                    return null;
                }
                p += len;
            }
        }
        return null;
    }

    private static int lastAloadVar(byte[] code, int beforeOffset) {
        int p = 0;
        int last = -1;
        while (p < beforeOffset) {
            int op = code[p] & 0xFF;
            if (op == 0x19) {
                last = code[p + 1] & 0xFF;
            } else if (op >= 0x2A && op <= 0x2D) {
                last = op - 0x2A;
            }
            int len = instructionLength(code, p);
            if (len <= 0) {
                return -1;
            }
            p += len;
        }
        return last;
    }

    // ------------------------------------------------------------------
    // Application
    // ------------------------------------------------------------------

    private static byte[] applyEdit(byte[] classBytes, Edit edit) {
        Pool pool = Pool.parse(classBytes);
        int codeAttrOffset = findCodeAttributeOffset(classBytes, pool, edit.code);
        if (codeAttrOffset < 0) {
            return classBytes;
        }
        // Code attribute layout: name(2) length(4) max_stack(2) max_locals(2)
        // code_length(4) code[] exception_table_length(2) exception_table[]
        int codeDataOffset = codeAttrOffset + 14;
        int oldCodeLen = i4(classBytes, codeAttrOffset + 10);
        int exceptionTableOffset = codeDataOffset + oldCodeLen;
        int excCount = u2(classBytes, exceptionTableOffset);
        int attrsOffset = exceptionTableOffset + 2 + excCount * 8;
        int attrCount = u2(classBytes, attrsOffset);
        int insertAt = edit.offsetInCode;
        int n = edit.bytes.length;

        ByteArrayOutputStream out = new ByteArrayOutputStream(classBytes.length + 96);
        // header with updated pool count
        out.writeBytes(Arrays.copyOfRange(classBytes, 0, 8));
        int newCount = pool.count + edit.appender.size();
        out.write((newCount >>> 8) & 0xFF);
        out.write(newCount & 0xFF);
        // original pool entries
        out.writeBytes(Arrays.copyOfRange(classBytes, 10, pool.endPos));
        // appended pool entries
        for (int i = 0; i < edit.appender.tags.size(); i++) {
            int tag = edit.appender.tags.get(i);
            byte[] payload = edit.appender.payloads.get(i);
            out.write(tag);
            if (tag == 1) {
                out.write((payload.length >>> 8) & 0xFF);
                out.write(payload.length & 0xFF);
            }
            out.writeBytes(payload);
        }
        // fields/methods up to this Code attribute
        out.writeBytes(Arrays.copyOfRange(classBytes, pool.endPos, codeAttrOffset));
        // name, new length, max_stack, max_locals
        out.writeBytes(Arrays.copyOfRange(classBytes, codeAttrOffset, codeAttrOffset + 2));
        writeU4(out, i4(classBytes, codeAttrOffset + 2) + n);
        out.writeBytes(Arrays.copyOfRange(classBytes, codeAttrOffset + 6, codeDataOffset - 4));
        writeU4(out, oldCodeLen + n);
        // code with insertion
        out.writeBytes(Arrays.copyOfRange(edit.code, 0, insertAt));
        out.writeBytes(edit.bytes);
        out.writeBytes(Arrays.copyOfRange(edit.code, insertAt, oldCodeLen));
        // exception table
        writeU2(out, excCount);
        for (int i = 0; i < excCount; i++) {
            int base = exceptionTableOffset + 2 + i * 8;
            int startPc = u2(classBytes, base);
            int endPc = u2(classBytes, base + 2);
            int handlerPc = u2(classBytes, base + 4);
            if (startPc >= insertAt) {
                startPc += n;
            }
            if (endPc > insertAt) {
                endPc += n;
            }
            if (handlerPc >= insertAt) {
                handlerPc += n;
            }
            writeU2(out, startPc);
            writeU2(out, endPc);
            writeU2(out, handlerPc);
            writeU2(out, u2(classBytes, base + 6));
        }
        // attributes
        writeU2(out, attrCount);
        int attrPos = attrsOffset + 2;
        for (int i = 0; i < attrCount; i++) {
            int nameIndex = u2(classBytes, attrPos);
            int len = i4(classBytes, attrPos + 2);
            byte[] value = Arrays.copyOfRange(classBytes, attrPos + 6, attrPos + 6 + len);
            writeU2(out, nameIndex);
            byte[] adjusted = adjustAttribute(pool.utf8(nameIndex), value, insertAt, n);
            writeU4(out, adjusted.length);
            out.writeBytes(adjusted);
            attrPos += 6 + len;
        }
        // rest of the class
        out.writeBytes(Arrays.copyOfRange(classBytes, attrPos, classBytes.length));
        return out.toByteArray();
    }

    private static int findCodeAttributeOffset(byte[] classBytes, Pool pool, byte[] targetCode) {
        int pos = afterInterfaces(classBytes, pool);
        int fieldCount = u2(classBytes, pos);
        pos += 2;
        for (int i = 0; i < fieldCount; i++) {
            pos += 6;
            int attrs = u2(classBytes, pos);
            pos += 2;
            for (int a = 0; a < attrs; a++) {
                pos += 6 + i4(classBytes, pos + 2);
            }
        }
        int methodCount = u2(classBytes, pos);
        pos += 2;
        for (int i = 0; i < methodCount; i++) {
            pos += 6;
            int attrs = u2(classBytes, pos);
            pos += 2;
            for (int a = 0; a < attrs; a++) {
                int nameIndex = u2(classBytes, pos);
                int len = i4(classBytes, pos + 2);
                if ("Code".equals(pool.utf8(nameIndex))) {
                    byte[] candidate = Arrays.copyOfRange(classBytes, pos + 14, pos + 14 + i4(classBytes, pos + 10));
                    if (Arrays.equals(candidate, targetCode)) {
                        return pos;
                    }
                }
                pos += 6 + len;
            }
        }
        return -1;
    }

    private static List<byte[]> collectCodes(byte[] classBytes) {
        Pool pool = Pool.parse(classBytes);
        List<byte[]> codes = new ArrayList<>();
        int pos = afterInterfaces(classBytes, pool);
        int fieldCount = u2(classBytes, pos);
        pos += 2;
        for (int i = 0; i < fieldCount; i++) {
            pos += 6;
            int attrs = u2(classBytes, pos);
            pos += 2;
            for (int a = 0; a < attrs; a++) {
                pos += 6 + i4(classBytes, pos + 2);
            }
        }
        int methodCount = u2(classBytes, pos);
        pos += 2;
        for (int i = 0; i < methodCount; i++) {
            pos += 6;
            int attrs = u2(classBytes, pos);
            pos += 2;
            for (int a = 0; a < attrs; a++) {
                int nameIndex = u2(classBytes, pos);
                int len = i4(classBytes, pos + 2);
                if ("Code".equals(pool.utf8(nameIndex))) {
                    codes.add(Arrays.copyOfRange(classBytes, pos + 14, pos + 14 + i4(classBytes, pos + 10)));
                }
                pos += 6 + len;
            }
        }
        return codes;
    }

    /** Position right after access_flags/this/super/interfaces. */
    private static int afterInterfaces(byte[] classBytes, Pool pool) {
        int pos = pool.endPos + 6; // access_flags, this_class, super_class
        int interfaces = u2(classBytes, pos);
        return pos + 2 + interfaces * 2;
    }

    // ------------------------------------------------------------------
    // Attribute adjustment
    // ------------------------------------------------------------------

    private static byte[] adjustAttribute(String name, byte[] value, int insertAt, int n) {
        if (name == null) {
            return value;
        }
        if ("StackMapTable".equals(name)) {
            return adjustStackMapTable(value, insertAt, n);
        }
        if ("LineNumberTable".equals(name)) {
            int count = u2(value, 0);
            byte[] out = value.clone();
            for (int i = 0; i < count; i++) {
                int base = 2 + i * 4;
                int start = u2(value, base);
                if (start >= insertAt) {
                    writeU2At(out, base, start + n);
                }
            }
            return out;
        }
        if ("LocalVariableTable".equals(name) || "LocalVariableTypeTable".equals(name)) {
            int count = u2(value, 0);
            byte[] out = value.clone();
            for (int i = 0; i < count; i++) {
                int base = 2 + i * 10;
                int start = u2(value, base);
                int len = u2(value, base + 2);
                if (start >= insertAt) {
                    writeU2At(out, base, start + n);
                } else if (start + len > insertAt) {
                    writeU2At(out, base + 2, len + n);
                }
            }
            return out;
        }
        return value;
    }

    private static byte[] adjustStackMapTable(byte[] value, int insertAt, int n) {
        int count = u2(value, 0);
        List<Object[]> frames = new ArrayList<>();
        int pos = 2;
        int abs = 0;
        for (int i = 0; i < count; i++) {
            int frameType = value[pos] & 0xFF;
            int start = pos;
            int delta;
            if (frameType < 64) {
                delta = frameType;
                pos += 1;
            } else if (frameType < 128) {
                delta = frameType - 64;
                pos += 1;
                pos += verificationTypeLength(value, pos);
            } else if (frameType < 247) {
                delta = 0;
                pos += 1;
            } else if (frameType == 247) {
                delta = u2(value, pos + 1);
                pos += 3;
            } else if (frameType <= 251) {
                delta = u2(value, pos + 1);
                pos += 3;
            } else if (frameType <= 254) {
                delta = u2(value, pos + 1);
                pos += 3;
                int locals = frameType - 251;
                for (int l = 0; l < locals; l++) {
                    pos += verificationTypeLength(value, pos);
                }
            } else {
                delta = u2(value, pos + 1);
                int locals = u2(value, pos + 3);
                pos += 5;
                for (int l = 0; l < locals; l++) {
                    pos += verificationTypeLength(value, pos);
                }
                int stack = u2(value, pos);
                pos += 2;
                for (int s = 0; s < stack; s++) {
                    pos += verificationTypeLength(value, pos);
                }
            }
            abs += delta;
            frames.add(new Object[] {Integer.valueOf(abs), Arrays.copyOfRange(value, start, pos)});
        }

        ByteArrayOutputStream out = new ByteArrayOutputStream(value.length + 32);
        writeU2(out, count);
        int prev = 0;
        for (Object[] f : frames) {
            int absOffset = (Integer) f[0];
            if (absOffset >= insertAt) {
                absOffset += n;
            }
            int delta = absOffset - prev;
            prev = absOffset;
            writeFrame(out, (byte[]) f[1], delta);
        }
        return out.toByteArray();
    }

    private static void writeFrame(ByteArrayOutputStream out, byte[] raw, int delta) {
        int frameType = raw[0] & 0xFF;
        if (frameType < 64) {
            if (delta < 64) {
                out.write(delta);
            } else {
                out.write(251);
                writeU2(out, delta);
            }
            return;
        }
        if (frameType < 128) {
            if (delta < 64) {
                out.write(64 + delta);
            } else {
                out.write(247);
                writeU2(out, delta);
            }
            out.writeBytes(Arrays.copyOfRange(raw, 1, raw.length));
            return;
        }
        if (frameType <= 246) {
            out.writeBytes(raw);
            return;
        }
        if (frameType == 247) {
            out.write(247);
            writeU2(out, delta);
            out.write(raw[3]);
            return;
        }
        if (frameType <= 251) {
            out.write(frameType);
            writeU2(out, delta);
            return;
        }
        if (frameType <= 254) {
            out.write(frameType);
            writeU2(out, delta);
            out.writeBytes(Arrays.copyOfRange(raw, 3, raw.length));
            return;
        }
        out.write(255);
        writeU2(out, delta);
        out.writeBytes(Arrays.copyOfRange(raw, 3, raw.length));
    }

    private static int verificationTypeLength(byte[] value, int pos) {
        int tag = value[pos] & 0xFF;
        // TOP=0, INTEGER=1, FLOAT=2, DOUBLE=3, LONG=4, NULL=5,
        // UNINITIALIZED_THIS=6 (all 1 byte); OBJECT=7, UNINITIALIZED=8 (3 bytes)
        if (tag == 7 || tag == 8) {
            return 3;
        }
        return 1;
    }

    // ------------------------------------------------------------------
    // Instruction length table
    // ------------------------------------------------------------------

    private static int instructionLength(byte[] code, int p) {
        int op = code[p] & 0xFF;
        if (op == 0xAA || op == 0xAB) {
            int q = p + 1 + ((4 - ((p + 1) & 3)) & 3);
            if (op == 0xAA) {
                return q + 12 + (i4(code, q + 8) - i4(code, q + 4) + 1) * 4 - p;
            }
            return q + 8 + i4(code, q + 4) * 8 - p;
        }
        if (op == 0xC4) {
            return (code[p + 1] & 0xFF) == 0x84 ? 6 : 4;
        }
        if (op == 0x10 || op == 0x12) {
            return 2;
        }
        if (op == 0x11 || op == 0x13 || op == 0x14) {
            return 3;
        }
        if (op >= 0x15 && op <= 0x19) {
            return 2;
        }
        if (op >= 0x36 && op <= 0x3A) {
            return 2;
        }
        if (op == 0x84) {
            return 3;
        }
        if (op >= 0x99 && op <= 0xA8) {
            return 3;
        }
        if (op == 0xA9) {
            return 2;
        }
        if (op >= 0xB2 && op <= 0xB8) {
            return 3;
        }
        if (op == 0xB9 || op == 0xBA) {
            return 5;
        }
        if (op == 0xBB || op == 0xBD || op == 0xC0 || op == 0xC1) {
            return 3;
        }
        if (op == 0xBC) {
            return 2;
        }
        if (op == 0xC5) {
            return 4;
        }
        return 1;
    }

    // ------------------------------------------------------------------
    // Constant pool
    // ------------------------------------------------------------------

    private static final class Pool {
        int endPos;
        int count;
        List<Integer> tags = new ArrayList<>();
        List<byte[]> payloads = new ArrayList<>();

        static Pool parse(byte[] b) {
            Pool p = new Pool();
            p.count = u2(b, 8);
            int pos = 10;
            int slots = 0;
            while (slots < p.count - 1) {
                int tag = b[pos] & 0xFF;
                p.tags.add(tag);
                pos++;
                if (tag == 1) {
                    int len = u2(b, pos);
                    pos += 2;
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + len));
                    pos += len;
                    slots++;
                } else if (tag == 3 || tag == 4) {
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + 4));
                    pos += 4;
                    slots++;
                } else if (tag == 5 || tag == 6) {
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + 8));
                    pos += 8;
                    slots += 2;
                } else if (tag == 7 || tag == 8 || tag == 16 || tag == 19 || tag == 20) {
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + 2));
                    pos += 2;
                    slots++;
                } else if (tag == 15) {
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + 3));
                    pos += 3;
                    slots++;
                } else if (tag == 9 || tag == 10 || tag == 11 || tag == 12 || tag == 17 || tag == 18) {
                    p.payloads.add(Arrays.copyOfRange(b, pos, pos + 4));
                    pos += 4;
                    slots++;
                } else {
                    throw new IllegalStateException("unknown pool tag " + tag);
                }
            }
            p.endPos = pos;
            return p;
        }

        String utf8(int index) {
            if (index <= 0 || index >= tags.size() + 1 || tags.get(index - 1) != 1) {
                return null;
            }
            return new String(payloads.get(index - 1), java.nio.charset.StandardCharsets.UTF_8);
        }

        String methodRefOwner(int index) {
            int[] ref = methodRef(index);
            if (ref == null || ref[0] <= 0 || tags.get(ref[0] - 1) != 7) {
                return null;
            }
            return utf8(u2(payloads.get(ref[0] - 1), 0));
        }

        String methodRefName(int index) {
            int[] ref = methodRef(index);
            if (ref == null || ref[1] <= 0 || tags.get(ref[1] - 1) != 12) {
                return null;
            }
            return utf8(u2(payloads.get(ref[1] - 1), 0));
        }

        private int[] methodRef(int index) {
            if (index <= 0 || index >= tags.size() + 1) {
                return null;
            }
            int tag = tags.get(index - 1);
            if (tag != 9 && tag != 10 && tag != 11) {
                return null;
            }
            byte[] payload = payloads.get(index - 1);
            return new int[] {u2(payload, 0), u2(payload, 2)};
        }

        int methodRefIndex(String owner, String name, String desc) {
            for (int i = 0; i < tags.size(); i++) {
                int tag = tags.get(i);
                if (tag != 9 && tag != 10 && tag != 11) {
                    continue;
                }
                byte[] payload = payloads.get(i);
                int classIndex = u2(payload, 0);
                int nt = u2(payload, 2);
                if (classIndex <= 0 || nt <= 0 || tags.get(classIndex - 1) != 7 || tags.get(nt - 1) != 12) {
                    continue;
                }
                byte[] cls = payloads.get(classIndex - 1);
                byte[] ntPayload = payloads.get(nt - 1);
                if (owner.equals(utf8(u2(cls, 0)))
                        && name.equals(utf8(u2(ntPayload, 0)))
                        && desc.equals(utf8(u2(ntPayload, 2)))) {
                    return i + 1;
                }
            }
            return -1;
        }
    }

    private static final class PoolAppender {
        final int baseCount;
        final List<Integer> tags = new ArrayList<>();
        final List<byte[]> payloads = new ArrayList<>();

        PoolAppender(int baseCount) {
            this.baseCount = baseCount;
        }

        int size() {
            return tags.size();
        }

        int appendMethodRef(byte[] ownerBytes, byte[] nameBytes, byte[] descBytes) {
            int ownerUtf8 = append(1, ownerBytes);
            int classIndex = append(7, new byte[] {(byte) (ownerUtf8 >>> 8), (byte) ownerUtf8});
            int nameUtf8 = append(1, nameBytes);
            int descUtf8 = append(1, descBytes);
            int nt = append(12, new byte[] {
                    (byte) (nameUtf8 >>> 8), (byte) nameUtf8,
                    (byte) (descUtf8 >>> 8), (byte) descUtf8
            });
            return append(10, new byte[] {
                    (byte) (classIndex >>> 8), (byte) classIndex,
                    (byte) (nt >>> 8), (byte) nt
            });
        }

        private int append(int tag, byte[] payload) {
            tags.add(tag);
            payloads.add(payload);
            return baseCount + tags.size() - 1;
        }
    }

    private static final class Edit {
        final byte[] code;
        final int offsetInCode;
        final byte[] bytes;
        final PoolAppender appender;

        Edit(byte[] code, int offsetInCode, byte[] bytes, PoolAppender appender) {
            this.code = code;
            this.offsetInCode = offsetInCode;
            this.bytes = bytes;
            this.appender = appender;
        }
    }

    private static int u2(byte[] b, int pos) {
        return ((b[pos] & 0xFF) << 8) | (b[pos + 1] & 0xFF);
    }

    private static int i4(byte[] b, int pos) {
        return ((b[pos] & 0xFF) << 24) | ((b[pos + 1] & 0xFF) << 16)
                | ((b[pos + 2] & 0xFF) << 8) | (b[pos + 3] & 0xFF);
    }

    private static void writeU2(ByteArrayOutputStream out, int v) {
        out.write((v >>> 8) & 0xFF);
        out.write(v & 0xFF);
    }

    private static void writeU4(ByteArrayOutputStream out, int v) {
        out.write((v >>> 24) & 0xFF);
        out.write((v >>> 16) & 0xFF);
        out.write((v >>> 8) & 0xFF);
        out.write(v & 0xFF);
    }

    private static void writeU2At(byte[] out, int pos, int v) {
        out[pos] = (byte) ((v >>> 8) & 0xFF);
        out[pos + 1] = (byte) (v & 0xFF);
    }
}
