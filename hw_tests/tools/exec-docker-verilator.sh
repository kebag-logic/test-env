#!/bin/bash


if [ ! "$( docker container inspect -f '{{.State.Status}}' kl-container )" = "running" ]; then 
	echo "Container not running"
	echo "Starting it ..."
	docker start kl-container
fi

	docker exec -u kl-dev -it kl-container ${1}
