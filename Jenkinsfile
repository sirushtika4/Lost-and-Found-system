pipeline {

    agent {
        node {
            label 'rootless-docker'
            customWorkspace '/home/user/jenkins-agent-2/workspace/lost_found_system_clean'
        }
    }

    environment {
        FRONTEND_IMAGE = 'sirushtika4/lost-found-frontend'
        BACKEND_IMAGE  = 'sirushtika4/lost-found-backend'
        DOCKER_HOST = 'unix:///run/user/1001/docker.sock'
        DOCKER_CONTEXT = 'rootless'
        AZURE_HOST = '172.198.57.70'
        AZURE_URL = 'https://172-198-57-70.sslip.io'
    }

    stages {

        stage('Checkout GitHub') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/sirushtika4/Lost-and-Found-system.git'
            }
        }

        stage('Check Docker') {
            steps {
                sh '''
                    set -e
                    echo "Checking Docker..."
                    docker context show
                    docker version
                    docker info
                    echo "Docker is ready!"
                '''
            }
        }

        stage('Build Backend') {
            steps {
                sh '''
                    set -e
                    echo "Building Backend..."

                    docker build \
                        -t "$BACKEND_IMAGE:$BUILD_NUMBER" \
                        -t "$BACKEND_IMAGE:latest" \
                        -f server/Dockerfile ./server

                    echo "Backend build successful!"
                '''
            }
        }

        stage('Build Frontend') {
            steps {
                sh '''
                    set -e
                    echo "Building Frontend..."

                    docker build \
                        --build-arg VITE_API_URL=/api \
                        -t "$FRONTEND_IMAGE:$BUILD_NUMBER" \
                        -t "$FRONTEND_IMAGE:latest" \
                        -f client/Dockerfile ./client

                    echo "Frontend build successful!"
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu
                        set +x

                        export DOCKER_HOST=unix:///run/user/1001/docker.sock
                        unset DOCKER_CONTEXT
                        export DOCKER_CONFIG="$(mktemp -d)"

                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        echo "Logging in to Docker Hub..."

                        printf '%s' "$DOCKER_TOKEN" |
                            docker --host "$DOCKER_HOST" login \
                                -u "$DOCKER_USER" --password-stdin

                        echo "Pushing Backend..."

                        docker --host "$DOCKER_HOST" push \
                            "$BACKEND_IMAGE:$BUILD_NUMBER"

                        docker --host "$DOCKER_HOST" push \
                            "$BACKEND_IMAGE:latest"

                        echo "Pushing Frontend..."

                        docker --host "$DOCKER_HOST" push \
                            "$FRONTEND_IMAGE:$BUILD_NUMBER"

                        docker --host "$DOCKER_HOST" push \
                            "$FRONTEND_IMAGE:latest"

                        echo "Docker Hub push successful!"
                    '''
                }
            }
        }

        stage('Deploy to Azure VM') {
            steps {
                withCredentials([

                    usernamePassword(
                        credentialsId: 'dockerhub-credentials',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    ),

                    file(
                        credentialsId: 'azure_vm_key_file',
                        variable: 'SSH_KEY'
                    )

                ]) {
                    sh '''
                        set -eu
                        set +x

                        echo "=================================="
                        echo "STARTING AZURE CD DEPLOYMENT"
                        echo "=================================="

                        echo "Azure VM: $AZURE_HOST"
                        echo "Build: $BUILD_NUMBER"

                        # Validate SSH private key
                        test -s "$SSH_KEY"
                        chmod 600 "$SSH_KEY"
                        ssh-keygen -y -f "$SSH_KEY" >/dev/null

                        echo "SSH private key is valid!"

                        # Validate known hosts
                        test -r /home/user/.ssh/known_hosts

                        # Test SSH connection
                        echo "Testing Azure SSH..."

                        ssh \
                            -i "$SSH_KEY" \
                            -o IdentitiesOnly=yes \
                            -o BatchMode=yes \
                            -o ConnectTimeout=15 \
                            -o StrictHostKeyChecking=yes \
                            -o UserKnownHostsFile=/home/user/.ssh/known_hosts \
                            "azureuser@$AZURE_HOST" \
                            "echo AZURE_SSH_CONNECTION_SUCCESSFUL"

                        # Docker Hub login on Azure VM
                        echo "Logging in to Docker Hub..."

                        printf '%s' "$DOCKER_TOKEN" |
                            ssh \
                                -i "$SSH_KEY" \
                                -o IdentitiesOnly=yes \
                                -o BatchMode=yes \
                                -o StrictHostKeyChecking=yes \
                                -o UserKnownHostsFile=/home/user/.ssh/known_hosts \
                                "azureuser@$AZURE_HOST" \
                                "docker login -u '$DOCKER_USER' --password-stdin"

                        # Remote deployment
                        echo "Starting Azure deployment..."

                        ssh \
                            -i "$SSH_KEY" \
                            -o IdentitiesOnly=yes \
                            -o BatchMode=yes \
                            -o StrictHostKeyChecking=yes \
                            -o UserKnownHostsFile=/home/user/.ssh/known_hosts \
                            "azureuser@$AZURE_HOST" \
                            "BUILD_NUMBER='$BUILD_NUMBER' BACKEND_IMAGE='$BACKEND_IMAGE' FRONTEND_IMAGE='$FRONTEND_IMAGE' bash -s" <<'REMOTE_SCRIPT'

set -eu

echo "Connected to Azure VM!"

cd /opt/lost-found

trap 'docker logout >/dev/null 2>&1 || true' EXIT

# Check Docker
docker version

# Check Docker network
docker network inspect lost-and-found-system_default >/dev/null

# Check MongoDB
docker inspect \
    -f '{{.State.Running}}' \
    lost-found-mongodb | grep -qx true

echo "MongoDB is running!"

# Validate Compose configuration
docker compose -f azure-compose.yml config --quiet

# Pull current build images
echo "Pulling Backend image..."
docker pull "$BACKEND_IMAGE:$BUILD_NUMBER"

echo "Pulling Frontend image..."
docker pull "$FRONTEND_IMAGE:$BUILD_NUMBER"

# Update deployment image tags
docker tag \
    "$BACKEND_IMAGE:$BUILD_NUMBER" \
    "$BACKEND_IMAGE:azure"

docker tag \
    "$FRONTEND_IMAGE:$BUILD_NUMBER" \
    "$FRONTEND_IMAGE:azure"

# Deploy application
echo "Deploying application..."

docker compose \
    -f azure-compose.yml \
    up -d --no-build --force-recreate

# Check containers
docker compose -f azure-compose.yml ps

echo "AZURE APPLICATION DEPLOYED SUCCESSFULLY!"

REMOTE_SCRIPT

                        # Backend health check
                        echo "Checking Azure Backend..."

                        backend_ok=0

                        for i in $(seq 1 20); do
                            if curl -fsS "$AZURE_URL/api/health" >/dev/null; then
                                backend_ok=1
                                break
                            fi

                            echo "Waiting for backend..."
                            sleep 3
                        done

                        if [ "$backend_ok" -ne 1 ]; then
                            echo "BACKEND HEALTH CHECK FAILED!"
                            exit 1
                        fi

                        echo "BACKEND HEALTH CHECK SUCCESS!"

                        # Frontend health check
                        echo "Checking Azure Frontend..."

                        frontend_ok=0

                        for i in $(seq 1 20); do
                            if curl -fsS "$AZURE_URL/" >/dev/null; then
                                frontend_ok=1
                                break
                            fi

                            echo "Waiting for frontend..."
                            sleep 3
                        done

                        if [ "$frontend_ok" -ne 1 ]; then
                            echo "FRONTEND HEALTH CHECK FAILED!"
                            exit 1
                        fi

                        echo "FRONTEND HEALTH CHECK SUCCESS!"

                        echo "=================================="
                        echo "AZURE CD DEPLOYMENT SUCCESSFUL!"
                        echo "BUILD NUMBER: $BUILD_NUMBER"
                        echo "=================================="
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: CI AND AZURE CD DEPLOYMENT COMPLETED!'
        }

        failure {
            echo 'FAILURE: CHECK JENKINS CONSOLE OUTPUT.'
        }

        always {
            echo 'JENKINS CI/CD PIPELINE EXECUTION COMPLETED.'
        }
    }
}
