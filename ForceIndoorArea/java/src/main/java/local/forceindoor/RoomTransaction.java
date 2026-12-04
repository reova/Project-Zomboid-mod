package local.forceindoor;

import java.util.function.Consumer;

final class RoomTransaction {
    @FunctionalInterface
    interface Action { void run() throws Exception; }

    static void run(Action commit, Action rollback, Consumer<Exception> recoveryFailed) throws Exception {
        try { commit.run(); }
        catch (Exception failure) {
            try { rollback.run(); }
            catch (Exception recovery) {
                failure.addSuppressed(recovery);
                recoveryFailed.accept(recovery);
            }
            throw failure;
        }
    }
}
