#!/bin/bash
# Installs the plugins and creates the hms-pipeline job. Run once with sudo on the Jenkins server.
# Accounts and credentials are deliberately left to the Jenkins UI.
set -eu
home=/var/lib/jenkins
branch=${1:-main}
jar=$(mktemp --suffix=.jar)
url=$(curl -fsSL https://api.github.com/repos/jenkinsci/plugin-installation-manager-tool/releases/latest |
  grep -o 'https://[^"]*jenkins-plugin-manager-[0-9.]*\.jar' | head -1)
curl -fsSLo "$jar" "$url"
java -jar "$jar" --war /usr/share/java/jenkins.war -d "$home/plugins" --plugins \
  workflow-aggregator git github docker-workflow junit credentials-binding plain-credentials pipeline-stage-view
rm -f "$jar"
mkdir -p "$home/jobs/hms-pipeline"
cat > "$home/jobs/hms-pipeline/config.xml" <<XML
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job">
  <description>Hospital Management System CI/CD</description>
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps">
    <scm class="hudson.plugins.git.GitSCM" plugin="git">
      <configVersion>2</configVersion>
      <userRemoteConfigs><hudson.plugins.git.UserRemoteConfig>
        <url>https://github.com/laibaAttique/Hospital-Management-System-.git</url>
      </hudson.plugins.git.UserRemoteConfig></userRemoteConfigs>
      <branches><hudson.plugins.git.BranchSpec><name>*/$branch</name></hudson.plugins.git.BranchSpec></branches>
    </scm>
    <scriptPath>Jenkinsfile</scriptPath>
    <lightweight>true</lightweight>
  </definition>
  <triggers><com.cloudbees.jenkins.GitHubPushTrigger plugin="github"><spec></spec></com.cloudbees.jenkins.GitHubPushTrigger></triggers>
</flow-definition>
XML
chown -R jenkins:jenkins "$home/plugins" "$home/jobs"
systemctl restart jenkins
echo "SETUP=ok plugins: $(ls "$home/plugins" | grep -c '\.jpi$')"
