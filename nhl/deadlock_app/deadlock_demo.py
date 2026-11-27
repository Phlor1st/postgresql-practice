"""
Part 6 / 6-1: deadlock demo from an application (Python).

How it works:
1) Thread T1 starts transaction, updates row 1, then tries row 2.
2) Thread T2 starts transaction, updates row 2, then tries row 1.
3) PostgreSQL detects deadlock and cancels one transaction.

Requirements:
- pip install psycopg[binary]
- Update DSN below.
"""

from threading import Barrier, Thread
import psycopg
from psycopg.errors import DeadlockDetected


DSN = "host=localhost port=5432 dbname=postgres user=postgres password=postgres"
BARRIER = Barrier(2)


def tx_worker(name: str, first_id: int, second_id: int, delta: int) -> None:
    conn = psycopg.connect(DSN, autocommit=False)
    try:
        with conn.cursor() as cur:
            print(f"{name}: BEGIN")
            cur.execute(
                "UPDATE public.deadlock_wallets SET amount = amount + %s WHERE id = %s",
                (delta, first_id),
            )
            print(f"{name}: locked row id={first_id}")

            # Sync both threads so they hold different row locks
            BARRIER.wait()

            print(f"{name}: trying row id={second_id}")
            cur.execute(
                "UPDATE public.deadlock_wallets SET amount = amount - %s WHERE id = %s",
                (delta, second_id),
            )
            conn.commit()
            print(f"{name}: COMMIT")
    except DeadlockDetected as err:
        conn.rollback()
        print(f"{name}: DEADLOCK -> rollback ({err})")
    except Exception as err:  # noqa: BLE001
        conn.rollback()
        print(f"{name}: ERROR -> rollback ({err})")
    finally:
        conn.close()


def main() -> None:
    t1 = Thread(target=tx_worker, args=("T1", 1, 2, 10))
    t2 = Thread(target=tx_worker, args=("T2", 2, 1, 20))
    t1.start()
    t2.start()
    t1.join()
    t2.join()
    print("Done.")


if __name__ == "__main__":
    main()
