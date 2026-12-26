# Household Task Tracker

A web application for tracking household tasks and allowances for multiple family members.

## Features

- ✅ Track tasks for multiple family members with configurable weekly goals
- 🪙 Track savings and weekly allowance
- 📊 Progress bars showing task completion & progress with respect to week
- 💾 Persistent state shared across all devices on the network
- 📱 Mobile-friendly responsive design
- 🔄 Real-time state synchronization
- 🔒 Protected with simple user/password authentication (optional: set AUTH_DISABLED=true to bypass)

## Architecture

The application consists of:

- **Frontend**: HTML/CSS/JavaScript single-page application with dynamic configuration loading
- **Backend**: Flask API for state management + Cosmos DB for state storage
- **Storage**: Simple JSON file storage for configuration and state 
- **Deployment**: Docker container for easy deployment, using public Docker Hub registry

## Quick Start

### Option 1: Local Development with Python
1. **Prerequisites**

   - Python 3.8+ installed
   - Git for cloning the repository
   - dependencies installed via pip:
     ```bash
     pip install -r src/requirements.txt
     ```
   - create a `.env` file in the root directory with the following content:

     ```plaintext
     SECRET=your_secret_key
     APP_USERNAME=your_username
     APP_PASSWORD=your_password
     AUTH_DISABLED=false
     ```
2. **Run the Application**

   ```bash
   cd src
   python app.py
   ```

3. **Access the Application**
   - Open http://localhost:8080 in your browser
   - Login with the credentials from your `.env` file
   - Click the ⚙️ (settings) button to configure tasks and users
   - The app will be accessible from any device on your local network using your computer's IP address

4. **Optionally, use cosmos db emulator**

   - Download and install the Cosmos DB emulator from https://learn.microsoft.com/en-us/azure/cosmos-db/local-emulator
   - Start the emulator and ensure it's running
   - Update your `.env` file with the following settings:
   
      ```plaintext
      USE_COSMOS_DB=true
      COSMOS_ENDPOINT=https://localhost:8081
      COSMOS_KEY=your_emulator_key
   
   - Restart the application to use Cosmos DB for state storage
   
   now you should see logs indicating connection to Cosmos DB
   you can also verify by checking the emulator data explorer

   Note: When using the Cosmos DB emulator, ensure that your firewall settings allow connections to the emulator ports.

   ```
   
### Option 2: Docker Compose (production setup for the homeserver)

1. **Prerequisites**

   - Docker Desktop installed and running
   - Git for cloning the repository
   - the `proxy` Docker network exists (created by your nginx setup, or once via `docker network create proxy`)
   - create a `.env` file in the root directory with the following content:

     ```plaintext
     SECRET=your_secret_key
     APP_USERNAME=your_username
     APP_PASSWORD=your_password
     AUTH_DISABLED=false
     ```

   - Optionally, use the cosmos db emulator for local testing (see Development Environment Setup section)

2. **Deploy**

   ```bash
   # Using PowerShell (Windows)
   .\deploy.ps1

   # Using Bash (Linux/Mac/WSL)
   chmod +x deploy.sh
   ./deploy.sh
   ```

3. **Access the Application**
   - From any device: go through your reverse proxy (e.g. nginx on the shared `proxy` Docker network) - the app publishes no port on the server
   - Local dev only: open http://localhost:8080, which requires the gitignored `docker-compose.override.yml` (never copy it to the homeserver)
   - Login with the credentials from your `.env` file (skipped when AUTH_DISABLED=true)
   - Click the ⚙️ (settings) button to configure tasks and users

### Option 3: Deploy to Azure Container Apps (legacy — being phased out in favor of the home Docker setup)

In this option, the app will be deployed to Azure Container Apps and the image will be pushed to
the public docker hub registry.

1. **Prerequisites**

   - Azure subscription
   - Azure CLI installed and logged in
   - Docker Desktop installed and running

2. **Initialize and Deploy**

   - deploy the infrastructure using the provided script:
   ```bash
   ./deploy-infra.sh
   ```
   This is a one-time setup to create the necessary Azure resources.
   
   - run the bash script to build the docker image, push to docker hub and deploy to Azure:
   ```bash
   ./build-and-push.sh
   ```
   note: running `bash ./build-and-push.sh` on Windows requires Git Bash or WSL and can lead to
   issues with line endings. In that case, first open bash shell within powershell and then run the script.

   
   
3. **Access the Application**
   - The deployment will provide a public URL
   - Access from any device with internet connection

## Local Network Access

How other devices reach the app depends on how it is running:

- **Docker Compose (production)**: no port is published; the app is only reachable on the `proxy` Docker network, so all access goes through your reverse proxy (e.g. nginx on that network), which forwards to `household-tracker:8080`. Local dev can publish `127.0.0.1:8080` via the gitignored `docker-compose.override.yml`.
- **Direct Python (`python app.py`)**: the development server binds `0.0.0.0`, so `http://YOUR_IP_ADDRESS:8080` works from any device on the same network. Find your IP with `ipconfig` (Windows) or `ip addr show` (Linux/Mac).

## Development

### Project Structure

```text
household-tracker/
├── Dockerfile               # Container configuration
├── docker-compose.yml       # Production setup (homeserver, no published port)
├── docker-compose.override.yml # Local dev only (gitignored): publishes 127.0.0.1:8080
├── src/
│   ├── app.py               # Flask application code
│   ├── auth.py              # Shared auth_required decorator
│   ├── allowance_api.py     # Flask blueprint for allowance API
│   ├── cosmosdb_manager.py  # manager for Cosmos DB storage
│   ├── storage_factory.py   # Factory for storage backends (file or Cosmos DB)
│   ├── jsonfile_manager.py  # manager for JSON file storage
│   ├── requirements.txt     # Python dependencies
│   ├── static/
│   │   ├── index.html       # Main HTML file
│   │   ├── index.js         # Main frontend module
│   │   ├── configpage.html  # Configuration interface
│   │   ├── configpage.js    # Configuration management JavaScript
│   │   ├── week-progress.js # Week progress and date helpers
│   │   ├── ui-security.js   # Passcode prompt for guarded actions
│   │   ├── ui-toast.js      # Toast notification utilities
│   │   ├── style.css        # CSS styles (with dynamic colors)
│   │   └── openapi.json     # OpenAPI spec served to the /docs Swagger UI
│   └── templates/
│       ├── login.html       # HTML template for login page
│       └── swagger.html     # Swagger UI page
├── .dockerignore            # Docker ignore file
├── infra/
│   ├── main.bicep           # Azure infrastructure as code (legacy)
│   └── main.parameters.json # Azure infrastructure parameters (legacy)
├── deploy.sh / deploy.ps1   # Deployment scripts (Docker Compose)
├── deploy-infra.sh          # Azure infrastructure deployment script (legacy)
└── build-and-push.sh        # Build and push image to Docker Hub (legacy, Azure)
```

### API Endpoints

See [Swagger API Documentation](src/static/openapi.json) for detailed API endpoints.
or the /docs endpoint when running the app.

### State Management

The application uses a store and repository data persistence:

**Task State (`household_state.json`):**
```json
{
   "Milou":  {
      "choreList": [
         {
         "date": "2025-12-10",
         "name": "Take out trash"
         },
         {
         "date": "2025-12-11",
         "name": "Wash dishes"
         }
      ],
   "Luca":  {
      ... // similar structure as Milou
   }
}
```

The single household-wide week start date is stored separately in
`week_progress_state.json` for file storage and in one Cosmos DB document under
a fixed global partition key. It is shared across all users. Resetting task
state preserves this date; ending the week updates it.
The authenticated `GET /api/week-start` endpoint reads it, and `PUT
/api/week-start` accepts `{"startDate":"YYYY-MM-DD","localToday":"YYYY-MM-DD"}`.
Send `startDate: null` to clear it. Future dates are rejected against the
browser-supplied household-local `localToday`. The `/api/end-week` request also
requires `localToday`, so the backend does not depend on the server timezone.
The task cards show start-of-day and end-of-day progress markers for the week,
with both percentages beside the controls. The task progress bar is red when
behind the start-of-day marker, yellow between the markers, and green when ahead
of the end-of-day marker. Use
**Startdatum instellen** on the task tab to set or change the shared date without
changing chores or allowance. The current date (or an unset status) appears
beside the controls. Progress is recalculated when widgets refresh, and changes made on
another device are loaded on page reload. Browsers are assumed to use the
household's local timezone.
Run the week-progress tests with `node --experimental-default-type=module --test tests/week-progress.test.js`.

Note that the task state does not contain settings any more. This is now a part of the allowance API. For backward compatibility, the getstate endpoint will add the settings dynamically from the allowance API.

 For example:
```json
{
   "Milou": {
      "settings": {   // dynamically added
         "weeklyTasks": 7,
         "weeklyAllowance": 5.0,
         "currencySymbol": "$",
         "themeColor": "#4CAF50"
      },
      "choreList": [ ... ]
    },
   "Luca": {
      "settings": {...}, // dynamically added
      "choreList": [ ... ]
    }
   }
}
```

** Allowance API State: **

The allowance API stores user settings, account balance, and transaction history. Note that the structure may vary based on implementation. This example is for the file storage backend. This backend uses a single JSON file to store all user data.
   
```json
{
  "Milou": {
    "account": {
      "id": "account#Milou",
      "entityType": "account",
      "currentBalance": 0.0,
      "currency": "EUR",
      "settings": {
        "weeklyAllowance": 2.5,
        "tasksPerWeek": 9,
        "bonusPerExtraTask": 0.15,
        "maximumExtraTasks": 5
      },
      "lastUpdated": "2025-12-25T21:31:31.286417+00:00",
      "version": 17
    },
    "transactions": [
      {
        "id": "tx#Milou#2025-12-25T21:31:31.286417+00:00",
        "entityType": "transaction",
        "amount": 0.0,
        "type": "initial",
        "description": "Initial account creation",
        "timestamp": "2025-12-25T21:31:31.286417+00:00"
      }
    ]
  },
```
## Azure Deployment Details

### Resources Created

- **Container App**: Hosts the application
- **Container Apps Environment**: Provides the runtime environment
- **Cosmos DB Account**: Stores application state
- **Log Analytics Workspace**: Collects application logs

### Cost Optimization

- Uses Azure Container Apps consumption-based pricing
- Minimal resource allocation (0.25 CPU, 0.5GB memory)
- Auto-scaling from 1-3 replicas based on load
- Consumption-based Cosmos DB with low RU/s for cost-effective storage

### Security Features

- No hardcoded credentials
- CORS policy configured for web access
- Private networking support (optional)

## Troubleshooting

### Local Deployment Issues

1. **Docker not running**

   ```bash
   # Start Docker Desktop and wait for it to be ready
   docker info
   ```

2. **Port already in use**

   ```bash
   # Find what's using port 8080
   netstat -ano | findstr :8080  # Windows
   lsof -i :8080                 # Linux/Mac

   # Stop the conflicting service or change the port in deploy script
   ```

3. **Container won't start**

   ```bash
   # Check container logs
   docker logs household-tracker

   # Check if container is running
   docker ps -a
   ```

### Azure Deployment Issues

1. **Authentication errors**

   ```bash
   # Login to Azure
   az login
   azd auth login
   ```

2. **Resource quota issues**

   ```bash
   # Check available regions
   az account list-locations --output table

   # Try a different region in infra/main.parameters.json (AZURE_LOCATION)
   ```

3. **Deployment failures**

   ```bash
   # Check deployment logs
   azd logs

   # View resource status in Azure portal
   ```



## Development Environment Setup

For developers wanting to contribute or modify the application:

1. **Clone and Setup**
   ```bash
   git clone <repository-url>
   cd household-tracker
   python -m venv .venv
   source .venv/bin/activate  # Linux/Mac
   # or
   .venv\Scripts\activate     # Windows
   pip install -r src/requirements.txt
   ```

2. **Environment Variables**
   Create a `.env` file with:
   ```plaintext
   SECRET=your-development-secret-key
   APP_USERNAME=admin
   APP_PASSWORD=password
   DEBUG=true
   AUTH_DISABLED=false
   ```

3. **Run Development Server**
   ```bash
   cd src
   python app.py
   ```

4. **Access Development Features**
   - Main app: http://localhost:8080
   - Configuration: http://localhost:8080/config
   - API docs: Check the API endpoints section above

## Contributing

We welcome contributions! Here's how to get started:

1. **Fork the repository**
2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Set up development environment** (see Development Environment Setup above)
4. **Make your changes**
   - For configuration features: Test with the web interface
   - For backend changes: Test API endpoints with different configurations
   - For frontend changes: Test with multiple users and task configurations
5. **Test thoroughly**
   ```bash
   # Test locally with Docker
   .\deploy.ps1

   # Test different configurations through the web interface
   # Test state persistence across restarts
   ```
6. **Submit a pull request**

### Development Guidelines

- **Configuration Changes**: Always ensure backward compatibility
- **State Management**: Test state migration scenarios (adding/removing users, changing task counts)
- **Frontend**: Ensure responsive design works with different numbers of users and tasks
- **API**: Validate input data and provide meaningful error messages
- **Documentation**: Update README.md for new features

### Common Development Tasks

**Adding a New Configuration Option:**
1. Update the settings validation schema in `src/allowance_api.py` and the defaults in `src/jsonfile_manager.py`
2. Add UI controls in `src/static/configpage.html` and `src/static/configpage.js`
3. Test configuration persistence and state adaptation

**Adding a New API Endpoint:**
1. Add route in `app.py`
2. Add authentication if needed (`@auth_required`)
3. Add error handling and logging
4. Update API documentation in README

## License

This project is open source and available under the MIT License.
