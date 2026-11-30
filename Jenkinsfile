// Watch Boutique — Jenkins CI/CD Pipeline
pipeline {
    agent { label 'rootless-user-agent' }

    tools {
        nodejs 'node24'
    }

    environment {
        IMAGE_NAME = 'watch-boutique'
        IMAGE_TAG  = "ci-${env.BUILD_NUMBER}"
        SMOKE_PORT = '3001'
    }

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                sh 'node --version && npm --version && docker --version'
            }
        }

        stage('1. Backend - Unit & Integration Tests') {
            steps {
                dir('backend') {
                    sh 'npm ci'
                    sh 'npm test'
                }
            }
        }

        stage('2. Frontend - Typecheck & Production Build') {
            steps {
                dir('frontend') {
                    sh 'npm ci'
                    sh 'npm run build'
                }
            }
        }

        stage('3. Docker - Build Image') {
            steps {
                sh 'docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -f Dockerfile .'
            }
        }

        stage('4. Docker - Container Smoke Test') {
            steps {
                sh '''
                    set -e
                    docker rm -f test-boutique-app 2>/dev/null || true
                    docker run -d --name test-boutique-app \
                        -p ${SMOKE_PORT}:3000 \
                        -e NODE_ENV=production \
                        -e APP_ORIGIN=http://localhost:${SMOKE_PORT} \
                        ${IMAGE_NAME}:${IMAGE_TAG}
                    echo "Waiting for container..."
                    sleep 8
                    docker ps
                    curl --fail --retry 5 --retry-delay 2 http://localhost:${SMOKE_PORT}/api/health
                    curl --fail "http://localhost:${SMOKE_PORT}/api/products?limit=5"
                    curl --fail http://localhost:${SMOKE_PORT}/api/docs
                    echo "Smoke tests passed."
                '''
            }
        }

        stage('5. Trivy Security Scan') {
            steps {
                sh '''
                    if command -v trivy >/dev/null 2>&1; then
                        trivy image --severity CRITICAL,HIGH --ignore-unfixed \
                            --exit-code 0 ${IMAGE_NAME}:${IMAGE_TAG}
                    else
                        echo "Trivy not installed on agent - skipping scan."
                    fi
                '''
            }
        }

        stage('6. Deploy (docker compose)') {
            when { branch 'main' }
            environment {
                WEB_PORT   = '8082'
                APP_ORIGIN = 'http://localhost:8082'
            }
            steps {
                sh '''
                    docker compose down || true
                    docker compose up -d --build
                    docker compose ps
                '''
            }
        }
    }

    post {
        always {
            sh 'docker rm -f test-boutique-app 2>/dev/null || true'
        }
        success {
            echo "Pipeline SUCCEEDED - build ${env.BUILD_NUMBER}"
        }
        failure {
            echo "Pipeline FAILED - build ${env.BUILD_NUMBER}"
        }
    }
}
