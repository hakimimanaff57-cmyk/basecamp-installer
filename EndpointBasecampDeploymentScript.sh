#!/bin/bash

# PROXY_ADDR_PORT define proxy for software download. Use the following code snippet and fill the proxy information.
# PROXY_ADDR_PORT=''
# HTTP_PROXY is exported for compatibility purpose, remove it if it is not needed in your environment 
# export HTTP_PROXY=http://$PROXY_ADDR_PORT/
# export HTTPS_PROXY=http://$PROXY_ADDR_PORT/


if [[ $(/usr/bin/id -u) -ne 0 ]]; then
    echo You are not running as the root user.  Please try again with root privileges.
    logger -t "XBC" You are not running as the root user.  Please try again with root privileges.
    exit 1;
fi;

if ! type curl >/dev/null 2>&1; then
    echo "Please install CURL before running this script."
    logger -t "XBC" Please install CURL before running this script
    exit 1
fi

echo Downloading Endpoint Basecamp Agent package...
package='tmxbc_linux64.tgz'
rm -f /tmp/$package
sourceURL="https://apk-ap3.mgcp.trendmicro.com/packages/xbc/installer/6947a0cd-0d9a-4765-abdc-61b8baf2fa63"
CURLOPTIONS='--silent --tlsv1.2'
curl $sourceURL -o /tmp/$package $CURLOPTIONS
curlRet=$?
if [ $curlRet -eq 0 ];then
    if [[ -s /tmp/$package ]]; then
        echo Package downloaded to /tmp/$package
    fi
fi

extractedDir=/tmp/tmxbc
rm -rf $extractedDir
echo Extracting Endpoint Basecamp Agent package to $extractedDir ...
mkdir -p $extractedDir
tar -xvf /tmp/$package -C $extractedDir

cd $extractedDir
echo "The prerequisite verification Linux Endpoint Basecamp Deployment Instructions will be executed: https://docs.trendmicro.com/en-us/enterprise/trend-micro-xdr-help/LinuxDeployment"
echo Verify that the signature...
openssl cms -verify -binary -in checksum.p7 -inform DER -verify -content checksum -purpose any -certsout need_to_check.certs -out /dev/null
opensslCmsRet=$?
if [ $opensslCmsRet -ne 0 ]; then
    echo "Failed to verify the signature. Please contact Trend Vision One support."
    exit 1
fi

echo Verify the certificate...
issuerOutput=$(openssl crl2pkcs7 -nocrl -certfile need_to_check.certs | openssl pkcs7 -print_certs -noout)
if [[ $issuerOutput == *"Trend Micro, Inc."* && $issuerOutput == *"DigiCert Inc"* ]]; then
    echo "Verified"
else
    echo "Failed to verify the certificate. Please contact Trend Vision One support."
    exit 1
fi

echo Verify the checksum...
sha256sum -c checksum
checksumRet=$?
if [ $checksumRet -eq 0 ]; then
    echo "Verified"
else
    echo "Failed to verify the checksum. Please contact Trend Vision One support."
    exit 1
fi


echo Installing Endpoint Basecamp Agent package...
# For endpoint that require a proxy server to connect to external networks, use the following code snippet and fill the proxy information.
#./tmxbc install --proxyURL <IPv4 or IPv6 address of proxy server>
./tmxbc install
if [[ ! -s /opt/TrendMicro/EndpointBasecamp/bin/tmxbc ]]; then
    echo Failed to install the agent package. Please contact Trend Vision One support.
    logger -t "XBC" Failed to install the agent package. Please contact Trend Vision One support.
    exit 1
fi
echo Install the Endpoint Basecamp Agent package successfully

