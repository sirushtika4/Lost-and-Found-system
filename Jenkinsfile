pipeline {
    agent { label 'rootless-docker' }

    environment {
        FRONTEND_IMAGE = 'sirushtika4/lost-found-frontend'
        BACKEND_IMAGE  = 'sirushtika4/lost-found-backend'

        DOCKER_HOST = 'unix:///run/user/1001/docker.sock'
        DOCKER_CONTEXT = 'rootless'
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
                    echo "Docker Host: $DOCKER_HOST"

                    docker context show
                    docker version
                    docker info
                '''
            }
        }

        stage('Build Backend') {
            steps {
                sh '''
                    set -e

                    echo "Building Backend Docker Image..."

                    docker build \
                        -t "$BACKEND_IMAGE:$BUILD_NUMBER" \
                        -t "$BACKEND_IMAGE:latest" \
                        -f server/Dockerfile ./server

                    echo "Backend image built successfully!"
                '''
            }
        }

        stage('Build Frontend') {
            steps {
                sh '''
                    set -e

                    echo "Building Frontend Docker Image..."

                    docker build \
                        --build-arg VITE_API_URL=http://localhost:5000/api \
                        -t "$FRONTEND_IMAGE:$BUILD_NUMBER" \
                        -t "$FRONTEND_IMAGE:latest" \
                        -f client/Dockerfile ./client

                    echo "Frontend image built successfully!"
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
                        export DOCKER_CONTEXT=rootless

                        export DOCKER_CONFIG="$(mktemp -d)"
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        echo "Checking Docker connection..."
                        echo "Docker Host: $DOCKER_HOST"

                        docker --host "$DOCKER_HOST" version

                        echo "Logging in to Docker Hub..."

                        printf '%s' "$DOCKER_TOKEN" |
                            docker --host "$DOCKER_HOST" login \
                                -u "$DOCKER_USER" --password-stdin

                        echo "Pushing Backend Images..."

                        docker --host "$DOCKER_HOST" push \
                            "$BACKEND_IMAGE:$BUILD_NUMBER"

                        docker --host "$DOCKER_HOST" push \
                            "$BACKEND_IMAGE:latest"

                        echo "Pushing Frontend Images..."

                        docker --host "$DOCKER_HOST" push \
                            "$FRONTEND_IMAGE:$BUILD_NUMBER"

                        docker --host "$DOCKER_HOST" push \
                            "$FRONTEND_IMAGE:latest"

                        echo "All Docker images pushed successfully!"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'SUCCESS: Docker images built and pushed!'
        }

        failure {
            echo 'FAILURE: Check Jenkins Console Output.'
        }

        always {
            echo 'Jenkins Pipeline execution completed.'
        }
    }
}
