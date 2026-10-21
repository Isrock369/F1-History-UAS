# Mapping UI → OpenF1

| UI F1 HISTORY | Endpoint OpenF1 | Field utama |
|---|---|---|
| Kalender Grand Prix | `/meetings?year=2025` | `meeting_key`, `meeting_name`, `location`, `country_code`, `circuit_image`, `date_start`, `date_end` |
| Detail GP / sesi akhir pekan | `/sessions?meeting_key=...` | `session_key`, `session_name`, `session_type`, `date_start`, `date_end` |
| Informasi pembalap | `/drivers?session_key=...` | `driver_number`, `full_name`, `team_name`, `team_colour`, `headshot_url` |
| Practice result | `/session_result?session_key=...` | `position`, `duration` (best lap), `number_of_laps` |
| Qualifying result | `/session_result?session_key=...` | `position`, `duration` array Q1/Q2/Q3 |
| Race result | `/session_result?session_key=...` | `position`, `duration`, `gap_to_leader`, `dnf`, `dns`, `dsq` |
| Driver standings | `/championship_drivers?session_key=...` | `position_current`, `points_current`, `points_start` |
| Constructor standings | `/championship_teams?session_key=...` | `team_name`, `position_current`, `points_current` |

Tidak ada hasil race/qualifying yang di-hardcode di aplikasi. UI dapat berubah mengikuti response OpenF1 untuk sesi yang dipilih.
