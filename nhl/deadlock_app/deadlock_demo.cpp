#include <chrono>
#include <exception>
#include <iostream>
#include <string>
#include <thread>

#include <pqxx/pqxx>

// Build idea (MSYS2/MinGW example):
// g++ -std=c++17 deadlock_demo.cpp -lpqxx -lpq -o deadlock_demo
//
// Run:
// 1) Update connection string below (dbname/user/password/host/port).
// 2) Start program. Two threads start two concurrent transactions.
// 3) One transaction should fail with "deadlock detected".

static const std::string CONN_STR =
    "host=127.0.0.1 port=5432 dbname=postgres user=postgres password=postgres";

void worker_a() {
    try {
        pqxx::connection conn(CONN_STR);
        pqxx::work tx(conn);

        std::cout << "[A] BEGIN\n";
        tx.exec0("UPDATE public.deadlock_wallets SET amount = amount - 100 WHERE id = 1");
        std::cout << "[A] locked row id=1\n";

        std::this_thread::sleep_for(std::chrono::seconds(2));

        std::cout << "[A] trying to lock row id=2\n";
        tx.exec0("UPDATE public.deadlock_wallets SET amount = amount + 100 WHERE id = 2");
        tx.commit();
        std::cout << "[A] COMMIT\n";
    } catch (const std::exception &e) {
        std::cout << "[A] ERROR: " << e.what() << "\n";
    }
}

void worker_b() {
    try {
        pqxx::connection conn(CONN_STR);
        pqxx::work tx(conn);

        std::cout << "[B] BEGIN\n";
        tx.exec0("UPDATE public.deadlock_wallets SET amount = amount - 50 WHERE id = 2");
        std::cout << "[B] locked row id=2\n";

        std::this_thread::sleep_for(std::chrono::seconds(2));

        std::cout << "[B] trying to lock row id=1\n";
        tx.exec0("UPDATE public.deadlock_wallets SET amount = amount + 50 WHERE id = 1");
        tx.commit();
        std::cout << "[B] COMMIT\n";
    } catch (const std::exception &e) {
        std::cout << "[B] ERROR: " << e.what() << "\n";
    }
}

int main() {
    std::cout << "Deadlock demo started...\n";
    std::thread t1(worker_a);
    std::thread t2(worker_b);

    t1.join();
    t2.join();

    std::cout << "Done. Check output: one thread should report deadlock.\n";
    return 0;
}
