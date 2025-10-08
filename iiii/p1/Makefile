BBLU		=	\033[1;34m
BGREEN		=	\033[1;32m
BRED		=	\033[1;31m
BLU			=	\033[0;34m
GRN			=	\033[0;32m
RED			=	\033[0;31m
RST			=	\033[0m

NAME = p1

USERNAME := $(shell whoami)

all: print_header up clean

print_header:
	@echo "$(BBLU)╔══════════════════════════════════════════════════════════════╗"
	@echo "$(BBLU)║$(BGREEN)  ██╗  ██╗██████╗  ██████╗ ███████╗███████╗$(BBLU)  ║"
	@echo "$(BBLU)║$(BGREEN)  ██║  ██║██╔══██╗██╔═══██╗██╔════╝██╔════╝$(BBLU)  ║"
	@echo "$(BBLU)║$(BGREEN)  ██████║██████╔╝██║   ██║███████╗█████╗  $(BBLU)  ║"
	@echo "$(BBLU)║$(BGREEN)  ██╔══██║██╔══██╗██║   ██║╚════██║██╔══╝  $(BBLU)  ║"
	@echo "$(BBLU)║$(BGREEN)  ██║  ██║██║  ██║╚██████╔╝███████║███████╗$(BBLU)  ║"
	@echo "$(BBLU)║$(BGREEN)  ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚══════╝╚══════╝$(BBLU)  ║"
	@echo "$(BBLU)║$(BRED)  ██╗  ██╗ ██████╗ ████████╗$(BBLU)                    ║"
	@echo "$(BBLU)║$(BRED)  ██║  ██║██╔═══██╗╚══██╔══╝$(BBLU)                    ║"
	@echo "$(BBLU)║$(BRED)  ██████║██║   ██║   ██║   $(BBLU)                    ║"
	@echo "$(BBLU)║$(BRED)  ██╔══██║██║   ██║   ██║   $(BBLU)                    ║"
	@echo "$(BBLU)║$(BRED)  ██║  ██║╚██████╔╝   ██║   $(BBLU)                    ║"
	@echo "$(BBLU)║$(BRED)  ╚═╝  ╚═╝ ╚═════╝    ╚═╝   $(BBLU)                    ║"
	@echo "$(BBLU)║$(RST)        Kubernetes Cluster with k3s        $(BBLU)  ║"
	@echo "$(BBLU)║$(RST)         Master + Worker Nodes            $(BBLU)  ║"
	@echo "$(BBLU)╚══════════════════════════════════════════════════════════════╝"
	@echo "$(RST)"
.PHONY: print_header

up:
	vagrant up

down:
	vagrant destroy -f

clean:
	${RM} ./confs/token

s:
	vagrant ssh $(USERNAME)S

sw:
	vagrant ssh $(USERNAME)SW

.PHONY: all up down s sw