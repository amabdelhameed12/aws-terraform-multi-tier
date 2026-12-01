#!/bin/bash

# runs on the ec2 at first boot (rendered by terraform templatefile)

dnf update -y
dnf install epel-release -y
dnf install java-11-openjdk java-11-openjdk-devel -y
dnf install git maven wget mariadb105 -y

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

# point the app config to the aws endpoints instead of the vagrant hostnames
cd /tmp/vprofile-project
PROPS=src/main/resources/application.properties
sed -i "s|^jdbc.url=.*|jdbc.url=jdbc:mysql://${db_endpoint}:3306/accounts?useUnicode=true\&characterEncoding=UTF-8\&zeroDateTimeBehavior=convertToNull|" $PROPS
sed -i "s|^jdbc.username=.*|jdbc.username=admin|" $PROPS
sed -i "s|^jdbc.password=.*|jdbc.password=${db_password}|" $PROPS
sed -i "s|^memcached.active.host=.*|memcached.active.host=${mc_endpoint}|" $PROPS
sed -i "s|^rabbitmq.address=.*|rabbitmq.address=${rmq_endpoint}|" $PROPS
sed -i "s|^rabbitmq.port=.*|rabbitmq.port=5671|" $PROPS
sed -i "s|^rabbitmq.username=.*|rabbitmq.username=admin|" $PROPS
sed -i "s|^rabbitmq.password=.*|rabbitmq.password=${mq_password}|" $PROPS

# build and deploy as ROOT
mvn install

systemctl stop tomcat
rm -rf /usr/local/tomcat/webapps/*
cp target/vprofile-v2.war /usr/local/tomcat/webapps/ROOT.war
chown -R tomcat.tomcat /usr/local/tomcat/webapps

systemctl start tomcat
systemctl enable tomcat