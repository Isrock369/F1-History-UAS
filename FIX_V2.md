# V2 Fix: Home & Standings OpenF1 429

Perubahan utama:
1. Bottom tabs sekarang lazy-loaded. Hanya tab yang sedang dibuka yang membuat request.
2. Semua request OpenF1 diserialkan dan diberi jeda 900 ms.
3. HTTP 429 otomatis retry dengan backoff / Retry-After.
4. Cache memory diperpanjang menjadi 30 menit untuk mengurangi request berulang.

OpenF1 tetap menjadi satu-satunya sumber data F1 untuk kalender, sesi, driver, hasil sesi, dan klasemen.
