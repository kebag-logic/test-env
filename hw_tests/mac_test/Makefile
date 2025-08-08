PYTHON := python3
PIP := pip3
SUDO := sudo
REQ_FILE := requirements.txt
SRC_DIR := src
EXEC_NAME := ethernet_tester.py

install:
	$(PIP) install -r $(REQ_FILE)

run-sudo:
	$(SUDO) $(PYTHON) $(SRC_DIR)/$(EXEC_NAME)

.PHONY: install run-sudo