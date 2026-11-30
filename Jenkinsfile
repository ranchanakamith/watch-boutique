// ============================================================
//  Watch Boutique — Jenkins CI/CD Pipeline (Declarative)
//  Mirrors the GitHub Actions pipeline:
//    1. Backend unit & integration tests
//    2. Frontend typecheck & production build
//    3. Docker build + container smoke test (+ optional Trivy scan)
//    4. Deploy with docker compose (CD)
//
//  Prerequisites on the Jenkins agent:
//    - Docker Engine + Compose plugin installed, and the
//      'jenkins' user added to the 'docker' group.
//    - A NodeJS tool named 'node24' configured in:
//      Manage Jenkins -> Tools -> NodeJS installations.
//    - Plugins: Pipeline, Git, NodeJS, Docker Pipeline.
// ============================================================

pipeline {
    agent any

    tools {
        // Must match the NodeJS installation name in Manage Jenkins -> Tools
        nodejs 'node24'
    }

    environment {
        IMAGE_NAME = 'watch-boutique'
        IMAGE_TAG  = "ci-${env.BUILD_NUMBER}"
        // Host port used only for the throwaway smoke-test container
        SMOKE_PORT = '3001'
    }

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    stages {

        // --------------------------------------------------------
        stage('Checkout') {
            steps {
                checkout scm
                sh 'node --version && npm --version && docker --version'
            }
        }

        // --------------------------------------------------------
        stage('1. Backend - Unit & Integration Tests') {
            steps {
                dir('backend') {
                    sh 'npm ci'
                    sh 'npm test'
                }
            }
        }

        // --------------------------------------------------------
        stage('2. Frontend - Typecheck & Production Build') {
            steps {
                dir('frontend') {
                    sh 'npm ci'
                    sh 'npm run build'
                }
            }
        }

        // --------------------------------------------------------
        stage('3. Docker - Build Image') {
            steps {
                sh 'docker build -t ${IMAGE_NAME}:${IMAGE_TAG} -f Dockerfile .'
            }
        }

        // --------------------------------------------------------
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

                    echo "Waiting for container initialization..."
                    sleep 8
                    docker ps

                    echo "Probing health endpoint..."
                    curl --fail --retry 5 --retry-delay 2 http://localhost:${SMOKE_PORT}/api/health

                    echo "Probing catalog endpoint..."
                    curl --fail "http://localhost:${SMOKE_PORT}/api/products?limit=5"

                    echo "Probing API docs endpoint..."
                    curl --fail http://localhost:${SMOKE_PORT}/api/docs

                    echo "Smoke tests passed."
                '''
            }
        }

        // --------------------------------------------------------
        // Optional security scan. Skips cleanly if Trivy is not installed.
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

        // --------------------------------------------------------
        // Continuous Deployment: bring up the 3-container stack.
        // Runs only on the main branch. Uses the local PostgreSQL
        // container (no DATABASE_URL in the checkout = local DB).
        stage('6. Deploy (docker compose)') {
            when { branch 'main' }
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
            // Always clean up the throwaway smoke-test container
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
