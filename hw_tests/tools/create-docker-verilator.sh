#!/bin/bash

SCRIPT=$(realpath -s "$0")
SCRIPTPATH=$(dirname "$SCRIPT")
DOCK_CONTAINER_NAME=kl-container

# build image
cd $SCRIPTPATH

if [ -z "$(docker images -q kl/verilator-sandbox:latest 2> /dev/null)" ]; then
	echo "Docker image kl/verilator-sandbox:latest does not exists..."
	echo "Creating it..."
	docker build -t kl/verilator-sandbox . 
fi

if [ ! "$(docker ps -q -f name=$DOCK_CONTAINER_NAME  2> /dev/null)" ]; then
	docker create -it --name $DOCK_CONTAINER_NAME -v $SCRIPTPATH/../uvm-tests:/home/kl-dev/uvm-tests \
		--user kl-dev kl/verilator-sandbox:latest /bin/bash
fi
