// ============================================================
//  Watch Boutique — Jenkins CI/CD Pipeline (full auto-integration)
//  git push -> auto build -> test -> push to Docker Hub -> deploy to Azure VM
// ============================================================

pipeline {
    agent { label 'rootless-user-agent' }

    tools { nodejs 'node24' }

    environment {
        DOCKERHUB_USER = 'kamith01'
        IMAGE_TAG      = "build-${env.BUILD_NUMBER}"
        VM_HOST        = '172.198.48.165'
        VM_USER        = 'azureuser'
    }

    options {
        timestamps()
        timeout(time: 30, unit: 'MINUTES')
        disableConcurrentBuilds()
    }

    // Auto-trigger: poll GitHub every ~2 minutes and build on new commits
    triggers {
        pollSCM('H/2 * * * *')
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

        stage('3. Build & Push Docker Hub Images') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub',
                    usernameVariable: 'DH_USER',
                    passwordVariable: 'DH_PASS')]) {
                    sh '''
                        set -e
                        echo "$DH_PASS" | docker login -u "$DH_USER" --password-stdin

                        docker build -t $DOCKERHUB_USER/watch-boutique-backend:latest \
                                     -t $DOCKERHUB_USER/watch-boutique-backend:$IMAGE_TAG \
                                     -f backend/Dockerfile .
                        docker build -t $DOCKERHUB_USER/watch-boutique-frontend:latest \
                                     -t $DOCKERHUB_USER/watch-boutique-frontend:$IMAGE_TAG \
                                     -f frontend/Dockerfile .

                        docker push $DOCKERHUB_USER/watch-boutique-backend:latest
                        docker push $DOCKERHUB_USER/watch-boutique-backend:$IMAGE_TAG
                        docker push $DOCKERHUB_USER/watch-boutique-frontend:latest
                        docker push $DOCKERHUB_USER/watch-boutique-frontend:$IMAGE_TAG

                        docker logout
                    '''
                }
            }
        }

        stage('4. Deploy to Azure VM') {
            steps {
                withCredentials([sshUserPrivateKey(
                    credentialsId: 'azure-vm-ssh',
                    keyFileVariable: 'SSH_KEY')]) {
                    sh '''
                        ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" $VM_USER@$VM_HOST \
                          "docker compose pull && docker compose up -d && docker compose ps"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo "Deployed build ${env.BUILD_NUMBER} to http://${VM_HOST}:8080"
        }
        failure {
            echo "Pipeline failed - build ${env.BUILD_NUMBER}"
        }
    }
}
