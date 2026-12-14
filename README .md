# Lost and Found System

A campus community app for reporting lost belongings and returning found items. A finder can post an item, review ownership claims and confirm who should receive it. Approving a claim marks the item as resolved and rejects any other pending claims for that item.

## Try the return workflow

1. Sign in as the finder and report a found item, such as a notebook. Leave one identifying detail out of the public description.
2. Use a second account in a private browser window. Browse to the open found item and submit a claim explaining the missing detail.
3. Return to the finder’s account and open **My Claims → Claims Received For My Items**. Review the explanation and approve or reject the claim.
4. Check **Claims I Submitted** in the second account to see the decision.

Users can also report lost items, edit their own reports and manage their profiles. Only open found items accept claims. Users cannot claim their own reports.

> The admin dashboard displays sample data. Its counts do not reflect live activity.

## Architecture

| Component | Responsibility |
| --- | --- |
| [React and Vite](client/) | Browser interface for reports, account management and claim review |
| [Node.js and Express](server/) | REST API, cookie-based JWT sessions, request validation and ownership checks |
| MongoDB and Mongoose | Store users and items, including claims embedded in each item |
| [Docker Compose](docker-compose.yml) | Runs the API and the Nginx frontend against a separately managed MongoDB instance |

## Local development

Use Node.js 22.12 or later in the 22.x series, npm and a running MongoDB instance. Run the following commands in PowerShell or a Unix shell.

### 1. Get the code

```sh
git clone https://github.com/sirushtika4/Lost-and-Found-system.git
cd Lost-and-Found-system
npm --prefix server ci
npm --prefix client ci
```

### 2. Configure the application

On first setup, copy [server/.env.example](server/.env.example) to `server/.env` and [client/.env.example](client/.env.example) to `client/.env`. Generate a private signing secret with the following command.

```sh
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
```

Paste the output into `JWT_SECRET` in `server/.env`. Keep secrets out of Git and out of all `VITE_` variables, which are visible to the browser.

| File | Variable | Local value |
| --- | --- | --- |
| server/.env | PORT | `5000` |
| server/.env | CLIENT_URL | `http://localhost:5173` |
| server/.env | AUTH_MODE | `local` |
| server/.env | MONGODB_URI | `mongodb://127.0.0.1:27017/lost_found_db` |
| client/.env | VITE_API_URL | `http://localhost:5000/api` |

The API requires the database name **lost_found_db** in the connection string. For MongoDB Atlas, include that name before any query parameters.

### 3. Start both services

Open two terminals in the repository root. In the first, start the API.

```sh
npm --prefix server run dev
```

Open [the health endpoint](http://localhost:5000/api/health). A healthy API returns HTTP 200 with `"database":"connected"`. If startup fails, check the MongoDB connection and signing secret first.

In the second terminal, start the frontend.

```sh
npm --prefix client run dev
```

Open [http://localhost:5173](http://localhost:5173). If Vite selects another port, update `CLIENT_URL` to the exact browser origin and restart the API.

## Run with Docker Compose

For a containerized demo, use Docker Desktop with Compose and a running MongoDB instance. The default Compose file builds both application images. It does **not** start MongoDB.

1. Copy [.env.example](.env.example) to `.env` in the repository root. Set `JWT_SECRET` using the generator above.
2. Keep `CLIENT_URL=http://localhost:8080` and `VITE_API_URL=http://localhost:5000/api`. The default MongoDB hostname, `host.docker.internal`, points to the Docker Desktop host. If MongoDB runs elsewhere, supply a URI reachable from the backend container.
3. Start the stack from the repository root.

```sh
docker compose up -d --build
docker compose ps
```

Open [http://localhost:8080](http://localhost:8080). Check startup errors with `docker compose logs backend`. Rebuild the frontend after changing its API URL. Stop both containers with `docker compose down`.

## Checks

Run these commands from the repository root after installing dependencies.

```sh
npm --prefix server test
npm --prefix client run lint
npm --prefix client run build
```

The default server test run skips database integration tests. See [the server tests](server/test/) for the individual opt-in flags and [the test database configuration](docker-compose.auth-test.yml) for the isolated MongoDB instance on port 27018.

## Deployment

The [Jenkins pipeline](Jenkinsfile) checks out main, builds the backend and frontend images, pushes them to Docker Hub and deploys them to an Azure VM. The pipeline requires configured credentials and a prepared host.

- [Terraform](terraform/) defines the infrastructure.
- [Ansible](ansible/site.yml) configures the host.
- [Azure Compose](ansible/azure-compose.yml) and [Caddy](ansible/Caddyfile) define the deployed services and reverse proxy.

For deployment, review [authentication settings](AUTHENTICATION.md) and [MongoDB configuration](MONGODB-GUIDE.md). Local authentication accepts only loopback frontend origins.

## Further reading

[API integration](API-INTEGRATION.md) · [Item reports](ITEMS-GUIDE.md) · [Claims](CLAIMS-GUIDE.md) · [Docker guide](DOCKER-GUIDE.md)
