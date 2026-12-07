pipeline {
    agent any

    environment {
        AWS_DEFAULT_REGION = 'eu-north-1'
        TF_DIR = 'envs/dev'
        AWS_ACCESS_KEY_ID = credentials('aws-access-key-id')
        AWS_SECRET_ACCESS_KEY = credentials('aws-secret-access-key')
    }



    stages {
        stage('Init') {
            steps {
                echo 'Initializing Terraform...'
                dir(env.TF_DIR) {
                    sh 'terraform init'
                }
            }
        }

        stage('Plan') {
            steps {
                echo 'Running Terraform plan...'
                dir(env.TF_DIR) {
                    sh 'terraform plan -out=tfplan'
                }
            }
        }

        stage('Apply') {
            steps {
                input message: 'Apply Terraform changes?'
                echo 'Applying Terraform changes...'
                dir(env.TF_DIR) {
                    sh 'terraform apply -auto-approve tfplan'
                }
            }
        }
        stage('trigger deploy-app') {
            steps {
                build job: 'deploy-app', wait: true
            }
        }
    }

    post {
        always {
            cleanWs()
        }
    }
}