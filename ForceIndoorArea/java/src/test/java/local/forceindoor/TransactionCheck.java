package local.forceindoor;

import java.io.IOException;
import java.util.*;

final class TransactionCheck {
    static void run() throws Exception {
        List<Integer> rooms = new ArrayList<>(), records = new ArrayList<>();
        boolean[] blocked = {false};
        RoomTransaction.run(() -> rooms.add(1), () -> rooms.clear(), e -> blocked[0] = true);
        records.add(1);
        TestMain.check(rooms.equals(records) && !blocked[0], "successful commit records actual rooms");
        rooms.clear(); records.clear();
        try {
            RoomTransaction.run(() -> {
                rooms.add(2);
                throw new UnsupportedOperationException("post-processing");
            }, () -> rooms.clear(), e -> blocked[0] = true);
            records.add(2);
        } catch (UnsupportedOperationException expected) {}
        TestMain.check(rooms.isEmpty() && records.isEmpty(), "post-creation exception leaves no unrecorded indoor room");
        try {
            RoomTransaction.run(() -> {
                rooms.add(3);
                throw new IOException("ledger restoration");
            }, () -> rooms.clear(), e -> blocked[0] = true);
        } catch (IOException expected) {}
        TestMain.check(rooms.isEmpty(), "checked cleanup exception also rolls back");
        rooms.add(4); records.add(4);
        try {
            RoomTransaction.run(() -> {
                rooms.clear();
                throw new UnsupportedOperationException("refresh after deletion");
            }, () -> rooms.add(4), e -> blocked[0] = true);
            records.clear();
        } catch (UnsupportedOperationException expected) {}
        TestMain.check(rooms.equals(records), "failed deletion restores room and retains its record");
        try {
            RoomTransaction.run(() -> { throw new IOException("primary"); },
                () -> { throw new IOException("rollback"); }, e -> blocked[0] = true);
            throw new AssertionError("Expected injected failure");
        } catch (IOException failure) {
            TestMain.check(blocked[0] && failure.getSuppressed().length == 1,
                "rollback failure blocks further mutation and preserves both errors");
        }
    }
}
