#!/bin/sh
echo "$HARBOR_PASSWORD" | docker login -u "$HARBOR_USERNAME" --password-stdin vccr.io
