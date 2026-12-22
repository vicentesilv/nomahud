#!/bin/sh
set -eu

backend_host="${NOMAHUD_BACKEND_HOST:-nomahud-back}"
sed "s/__NOMAHUD_BACKEND_HOST__/${backend_host}/g" \
  /etc/nginx/conf.d/default.conf.template \
  > /etc/nginx/conf.d/default.conf
