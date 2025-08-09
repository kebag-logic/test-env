PYTHON := python3
PIP := pip3
SUDO := sudo
REQ_FILE := requirements.txt
SRC_DIR := src
EXEC_NAME := ethernet_tester.py
TEST := pytest
TEST_DIR := test
TEST_NAME := ethernet_tester_test.py
LINT := flake8

install:
	$(PIP) install -r $(REQ_FILE)

lint:
	$(LINT) $(SRC_DIR)/ $(TEST_DIR)/ --max-line-length=100

test:
	PYTHONPATH=$(PWD) $(TEST) $(TEST_DIR)/$(TEST_NAME) -v

check: lint test

run-sudo:
	$(SUDO) $(PYTHON) $(SRC_DIR)/$(EXEC_NAME)

.PHONY: install lint test check run-sudo