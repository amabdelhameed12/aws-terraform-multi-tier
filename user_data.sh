#!/bin/bash

# runs on the ec2 at first boot (rendered by terraform templatefile)

dnf update -y
dnf install epel-release -y
dnf install java-11-openjdk java-11-openjdk-devel -y
dnf install git maven wget mariadb105 -y

# the app config uses these hostnames, point them to the aws endpoints
cat <<EOF >> /etc/hosts
${db_endpoint}   db01.vprofile.in
${mc_endpoint}   mc01.vprofile.in
${rmq_endpoint}  rmq01.vprofile.in
EOF

# tomcat 9
cd /tmp/
wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.75/bin/apache-tomcat-9.0.75.tar.gz
tar xzvf apache-tomcat-9.0.75.tar.gz

useradd --home-dir /usr/local/tomcat --shell /sbin/nologin tomcat
mkdir -p /usr/local/tomcat
cp -r /tmp/apache-tomcat-9.0.75/* /usr/local/tomcat/
chown -R tomcat.tomcat /usr/local/tomcat

cat <<EOF > /etc/systemd/system/tomcat.service
[Unit]
Description=Tomcat
After=network.target

[Service]
User=tomcat
WorkingDirectory=/usr/local/tomcat
Environment=JAVA_HOME=/usr/lib/jvm/java-11-openjdk
Environment=JRE_HOME=/usr/lib/jvm/java-11-openjdk
Environment=CATALINA_HOME=/usr/local/tomcat
Environment=CATALINA_BASE=/usr/local/tomcat
ExecStart=/usr/local/tomcat/bin/catalina.sh run
ExecStop=/usr/local/tomcat/bin/shutdown.sh
SyslogIdentifier=tomcat-%i

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload

# app source
cd /tmp/
git clone -b main https://github.com/hkhcoder/vprofile-project.git

# load the schema into rds
mariadb -h ${db_endpoint} -u admin -p${db_password} accounts < /tmp/vprofile-project/src/main/resources/db_backup.sql

# build and deploy as ROOT
cd /tmp/vprofile-project
mvn install

systemctl stop tomcat
rm -rf /usr/local/tomcat/webapps/*
cp target/vprofile-v2.war /usr/local/tomcat/webapps/ROOT.war
chown -R tomcat.tomcat /usr/local/tomcat/webapps

systemctl start tomcat
systemctl enable tomcat