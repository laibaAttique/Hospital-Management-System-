pipeline {
  agent any

  triggers { githubPush() }

  options {
    disableConcurrentBuilds()
    timeout(time: 90, unit: 'MINUTES')
  }

  parameters {
    string(name: 'CLEANUP_DELAY_MINUTES', defaultValue: '15', description: 'Time to inspect the app and dashboards before cleanup')
    booleanParam(name: 'RUN_CLEANUP', defaultValue: true, description: 'Remove containers, images and Kubernetes resources at the end')
  }

  environment {
    TAG = "${env.BUILD_NUMBER}"
    DOCKERHUB = credentials('dockerhub')          // username + access token
    DOCKERHUB_USER = "${DOCKERHUB_USR}"
    DB_PASSWORD = credentials('hms-db-password')
    JWT_SECRET = credentials('hms-jwt-secret')
    GRAFANA_PASSWORD = credentials('hms-grafana-password')
  }

  stages {
    stage('Code Fetch') {
      steps {
        checkout scm
        sh '''
          echo "Repository: $(git config --get remote.origin.url)"
          echo "Branch:     ${GIT_BRANCH}"
          git log -1 --format="Commit:     %h %an - %s"
          git status --short --branch
        '''
      }
    }

    stage('Code Build') {
      failFast true
      parallel {
        stage('auth-service') {
          agent { docker { image 'node:20-alpine'; reuseNode true } }
          environment { HOME = "${WORKSPACE}/.home-auth" }
          steps { dir('services/auth-service') { sh 'npm ci && node --check server.js' } }
        }
        stage('appointment-service') {
          agent { docker { image 'node:20-alpine'; reuseNode true } }
          environment { HOME = "${WORKSPACE}/.home-appointment" }
          steps { dir('services/appointment-service') { sh 'npm ci && node --check server.js' } }
        }
        stage('frontend') {
          agent { docker { image 'node:20-alpine'; reuseNode true } }
          environment { HOME = "${WORKSPACE}/.home-frontend" }
          steps { dir('frontend') { sh 'npm ci && npm run build' } }
        }
      }
    }

    stage('Unit Testing') {
      agent { docker { image 'node:20-alpine'; reuseNode true } }
      steps {
        dir('services/auth-service') { sh 'npm test' }
        dir('services/appointment-service') { sh 'npm test' }
      }
      post { always { junit 'services/*/reports/junit.xml' } }
    }

    stage('Docker Images') {
      steps {
        sh 'docker compose build auth-service appointment-service frontend'
        sh '''
          echo "$DOCKERHUB_PSW" | docker login -u "$DOCKERHUB_USR" --password-stdin
          for i in auth appointment frontend; do
            docker push "$DOCKERHUB_USER/hms-$i:$TAG"
          done
        '''
      }
      post { always { sh 'docker logout || true' } }
    }

    stage('Functional Testing') {
      steps {
        sh 'mkdir -p reports/selenium && docker compose --profile test run --build --rm selenium-tests'
      }
      post {
        always {
          junit 'reports/selenium/selenium.xml'
          archiveArtifacts artifacts: 'reports/selenium/**', allowEmptyArchive: true
          sh 'docker compose --profile test down -v'
        }
      }
    }

    stage('Kubernetes Deployment') {
      steps {
        sh 'minikube status || minikube start --driver=docker --cpus=2 --memory=4g'
        sh 'minikube addons enable metrics-server'
        sh 'scripts/deploy.sh'
        sh 'kubectl -n hms get deploy,svc,hpa,pvc,pods -o wide'
        sh 'curl -fsS --retry 10 --retry-all-errors "http://$(minikube ip):30080/health"'
      }
    }

    stage('Monitoring') {
      steps {
        sh 'kubectl -n monitoring get deploy,svc,pods'
        sh 'curl -fsS --retry 10 --retry-all-errors "http://$(minikube ip):30090/-/ready"'
        sh 'curl -fsS --retry 10 --retry-all-errors "http://$(minikube ip):30030/api/health"'
      }
    }

    stage('Cleanup') {
      when { expression { params.RUN_CLEANUP } }
      steps {
        sleep time: params.CLEANUP_DELAY_MINUTES.toInteger(), unit: 'MINUTES'
        sh 'scripts/cleanup.sh'
        sh '''
          docker compose --profile test down -v --remove-orphans
          for i in auth appointment frontend; do
            docker image rm "$DOCKERHUB_USER/hms-$i:$TAG" || true
          done
          docker image rm "hms-selenium:$TAG" || true
        '''
      }
    }
  }

  post {
    success { echo 'Pipeline completed successfully.' }
    failure { echo 'Pipeline failed: later stages were skipped.' }
  }
}
