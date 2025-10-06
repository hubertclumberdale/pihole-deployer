# Pi-hole Docker Setup

A Docker-based Pi-hole deployment for network-wide ad blocking and DNS management.

## Prerequisites

- SSH access to target Raspberry Pi

## Quick Start

### 1. Environment Configuration

Create a `.env` file in the same directory as `docker-compose.yml`:

```bash
cp .env.example .env
```

Edit the `.env` file with your specific configuration values.

> **⚠️ Important**: The `.env` file contains sensitive information and should never be committed to version control.

### 2. Deploy the Stack

```bash
make bootstrap
```

**Note**: During setup, the process will:
- Connect to the Raspberry Pi via SSH and copy the needed files
- It'll install Docker
- It builds the compose and runs the containers
### 3. Cleanup (Optional)

To remove the entire stack:

```bash
make cleanup
```

## Configuration

- DNS blocking takes effect immediately for clients configured to use the Pi-hole DNS server
- Access the Pi-hole admin interface at `http://<pi-ip>:80/admin` after deployment
- Default DNS upstream servers can be configured in the `.env` file

## Troubleshooting

- Verify SSH connectivity to the Raspberry Pi before running bootstrap
- Check Docker logs if services fail to start: `docker-compose logs`

## Security Notes

- Change default passwords in the `.env` file
- Consider using HTTPS for the admin interface in production
- Regularly update the Pi-hole Docker image for security patches