#!/bin/bash

SCRIPT=$(realpath -s "$0")
SCRIPTPATH=$(dirname "$SCRIPT")
NAME=kl/verilator

# build image

if [ -z "$(docker images -q kl/verilator-sandbox:latest 2> /dev/null)" ]; then
	echo "Docker image kl/verilator-sandbox:latest does not exists..."
	echo "Creating it..."
	docker build -t kl/verilator-sandbox . 
fi

if [ ! "$(docker ps -q -f name=kl-dev-container 2> /dev/null))" ]; then
	docker create -it --name kl-container -v $SCRIPTPATH/../uvm-tests:/home/kl-dev/uvm-tests \
		--user kl-dev kl/verilator-sandbox:latest /bin/bash
fi
