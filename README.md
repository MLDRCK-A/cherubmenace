# CherubMenace

A modular, self-hosted infrastructure project built on Debian Linux.

CherubMenace is my personal homelab and an ongoing practical
learning environment for Linux system administration,
containerization, networking, infrastructure monitoring,
and automated failure recovery.

Rather than relying on a single monolithic platform, I use
independent services with clearly defined responsibilities.

## Design Philosophy

Inspired by the Unix philosophy:

- Keep components modular and independently maintainable.
- Separate application data from deployment configurations.
- Isolate failures wherever possible.
- Verify dependencies before starting services.
- Monitor actual functionality, not just process availability.
- Automate repetitive administration tasks.
- Prioritize maintainability over unnecessary complexity.

## Host Environment

| Component | Specification |
|---|---|
| Hardware | Lenovo ThinkCentre M73 |
| Operating system | Debian 13 (Trixie) |
| Architecture | x86-64 |
| Memory | 8 GB RAM |
| System storage | 128 GB SSD |
| General storage | 3 TB HDD |
| Surveillance storage | 4 TB HDD |
| Container runtime | Docker |
| Container orchestration | Docker Compose |
| Service management | systemd |
| Remote administration | SSH and Tailscale |

## Architecture

```text
                  Local / Remote Clients
                           |
                     Debian Linux
                           |
          +----------------+----------------+
          |                |                |
        Docker          systemd       Storage Layer
          |                |                |
     Application      Lifecycle       Internal SSD
       Services        Management      General HDD
          |                |           Surveillance HDD
          |                |
          |          Custom Scripts
          |                |
          |          Monitoring and
          |          Failure Recovery
          |
     Persistent Data
```

## Hosted Services

| Service | Purpose |
|---|---|
| FreshRSS | Self-hosted RSS aggregation |
| Frigate | Video surveillance and recording |
| Glances | System resource monitoring |
| Homepage | Central service dashboard |
| Nextcloud | Personal cloud and file storage |
| OliveTin | Web-based administrative actions |
| Open WebUI | Interface for AI model interaction |

Nextcloud uses MariaDB and Redis as supporting services.

OliveTin uses a custom Docker image extended with Wake-on-LAN
and SSH client functionality.

## Storage Architecture

Storage is divided according to workload and responsibility.

| Location | Responsibility |
|---|---|
| Internal SSD | Operating system, Docker, application data |
| /mnt/storage | General bulk storage and Nextcloud user files |
| /mnt/surveillance | Dedicated Frigate recordings and media |

Deployment definitions and persistent application data are
organized separately:

```text
/srv/docker/
├── compose/
└── appdata/
```

Frigate and Nextcloud use systemd-managed lifecycle services
to verify their required storage mounts before starting.

This reduces the risk of containers accidentally writing
bulk data to the operating system disk when an external
storage device is unavailable.

## Custom Infrastructure Automation

### Frigate Watchdog

Checks whether the Frigate container is running and attempts
recovery through its systemd lifecycle service when an
unexpected container failure occurs.

Respects intentional service shutdowns and verifies that
surveillance storage is mounted before attempting recovery.

### Frigate Memory Monitor

Periodically records container memory usage, available
system memory, and free swap space in CSV format.

Provides historical measurements for troubleshooting
resource consumption.

### Frigate Recording Monitor

Checks for recent recording files independently of container
running status.

A running container does not necessarily indicate that its
intended function is working correctly.

Missing recent recordings generate warnings in the system
journal.

### Storage Health Monitor

Records storage health indicators and storage-related
kernel messages.

Features include:

- Filesystem UUID verification.
- Dynamic root disk identification.
- Storage queue depth monitoring.
- Device state monitoring.
- Read-only filesystem detection.
- Disk utilization tracking.
- Boot ID correlation.
- Persistent journal cursor.
- Concurrent execution protection.
- Restrictive log file permissions.

Monitoring logs are stored on the general-purpose HDD
rather than exclusively on the operating system SSD.

## Scheduled Monitoring

| Task | Schedule |
|---|---|
| Frigate watchdog | 1 minute after previous completion |
| Frigate memory monitor | 5 minutes after previous completion |
| Frigate recording monitor | 5 minutes after previous completion |
| Storage health monitor | Every 5 minutes, calendar-based |

Each monitoring task has its own script, systemd service,
and systemd timer.

This allows individual components to be maintained,
disabled, or improved independently.

## Repository Structure

```text
cherubmenace/
├── compose/
│   ├── freshrss/
│   ├── frigate/
│   ├── glances/
│   ├── homepage/
│   ├── nextcloud/
│   ├── olivetin/
│   └── open-webui/
├── scripts/
├── systemd/
│   ├── services/
│   └── timers/
├── .gitignore
└── README.md
```

## Security and Privacy

This repository contains sanitized infrastructure
configurations derived from my operational homelab.

The following are intentionally excluded:

- Production credentials and environment files.
- SSH private keys.
- API keys and authentication tokens.
- Private network addresses.
- Machine-specific filesystem UUIDs.
- Application databases and personal files.
- Surveillance recordings and camera credentials.
- Production logs and backups.

Some services require privileged host access, host networking,
or access to the Docker socket. These permissions should
be reviewed before adapting the configurations to another
environment.

## Validation

The configurations were reviewed and validated on the
CherubMenace host on December 11, 2026.

- Seven Docker Compose configurations passed configuration
  validation.
- Four Bash scripts passed syntax validation.
- Ten systemd services and timers passed unit verification.
- The custom OliveTin Dockerfile was verified against
  its production counterpart.

Production configurations were not modified during
repository preparation.

## Deployment Notes

This repository documents an existing infrastructure
implementation. It is not a turnkey installation.

Adapting it to another host requires:

- Docker and Docker Compose.
- Appropriate storage devices and persistent mounts.
- Application-specific configuration.
- Locally generated credentials.
- Environment files based on the supplied templates.
- Correct installation paths and file permissions.
- Compatible hardware for Frigate acceleration.

The storage monitoring script requires replacing
REPLACE_WITH_STORAGE_UUID with the destination filesystem's
actual UUID.

The UUID can be obtained using:

    findmnt -n -M /mnt/storage -o UUID

Systemd units reference deployment files under
/srv/docker/compose and scripts under /usr/local/sbin.

The storage monitor should be installed with root ownership
and mode 750.

## Known Limitations

- The Frigate watchdog detects stopped containers but does
  not detect every possible application failure.
- Recording monitoring checks file freshness, not video
  integrity.
- Memory measurements use Docker's human-readable units
  despite the existing CSV column name.
- Monitoring warnings are recorded locally; external
  notification delivery is not yet implemented.
- Storage monitoring does not replace SMART diagnostics
  or independent backups.
- A complete host failure can interrupt local monitoring.
- Independent deployment and full disaster recovery
  have not been validated.

## Future Improvements

- External failure notifications.
- Automated backup and restoration workflows.
- Improved storage diagnostics.
- Additional application health checks.
- Deployment documentation and reproducibility.
- Continued reduction of unnecessary dependencies.

## About This Project

CherubMenace is an ongoing hands-on learning project.

Its development is driven by practical problems encountered
while operating real services, rather than by the desire
to accumulate technologies.

The goal is to build infrastructure that is understandable,
maintainable, and resilient while continuing to develop
practical system administration skills.
