# **************************************************************************** #
#                                                                              #
#                                                         :::      ::::::::    #
#    Makefile                                           :+:      :+:    :+:    #
#                                                     +:+ +:+         +:+      #
#    By: rperez-t <rperez-t@student.42belgium.be>   +#+  +:+       +#+         #
#                                                 +#+#+#+#+#+   +#+            #
#    Created: 2023/11/23 14:34:39 by rperez-t          #+#    #+#              #
#    Updated: 2026/12/09 23:00:00 by rperez-t         ###   ########.fr        #
#                                                                              #
# **************************************************************************** #

include mk/colors.mk
include mk/hint.mk
include mk/config.mk
include mk/sources.mk

all: $(NAME)

$(NAME): $(OBJS)
	@$(call run,$(AR) $(NAME) $(OBJS))

$(OBJ_DIR)/%.o: %.c $(HEADERS)
	@mkdir -p $(@D)
	@$(call run,$(CC) $(CFLAGS) -I $(INC_DIR) -c $< -o $@)

clean:
	@$(call remove,$(BUILD_DIR),Removing the objects of libft,objects of libft)

fclean: clean
	@$(call remove,$(NAME),Removing the library $(NAME))

re: fclean all

# The checks of tests/ on this machine, each on its build: make test-mandatory,
# make test-bonus, or make test for both (it fails when one check fails). make
# docker-mandatory and make docker-bonus run the same checks in the Docker
# image, which has every tool they use.
test: all
	@bash tests/mandatory.sh; m=$$?; bash tests/bonus.sh; s=$$((m + $$?)); exit $$((s > 255 ? 255 : s))

test-mandatory: all
	bash tests/mandatory.sh

test-bonus: all
	bash tests/bonus.sh

# Every rule rebuilds the image, so it always tests the current sources
# (docker's cache makes this instant when nothing changed).
docker-build:
	docker build -t $(DOCKER_IMAGE) .

# An interactive shell exits with the status of its last command, which says
# nothing about the rule: only 125, docker itself failing, is an error.
docker-shell: docker-build
	@docker run --rm -it $(DOCKER_IMAGE) bash || [ $$? -ne 125 ]

# The image builds libft.a from scratch on Linux, with the flags of mk/config.mk,
# then runs the checks (the exit status is the number of failed checks). The
# subject's libft has no bonus: docker-bonus runs tests/bonus.sh, which says so.
docker-mandatory: docker-build
	docker run --rm -e FORCE_COLOR $(DOCKER_IMAGE) bash tests/mandatory.sh

docker-bonus: docker-build
	docker run --rm -e FORCE_COLOR $(DOCKER_IMAGE) bash tests/bonus.sh

# Removes the test image once you are done with it.
docker-clean:
	@if docker image inspect $(DOCKER_IMAGE) >/dev/null 2>&1; then \
		$(call explain,Removing the docker image $(DOCKER_IMAGE)); \
		$(call run,docker rmi $(DOCKER_IMAGE)); \
	else \
		$(call warn,nothing to remove: there is no docker image $(DOCKER_IMAGE)); \
	fi

.PHONY: all clean fclean re test test-mandatory test-bonus \
	docker-build docker-shell docker-mandatory docker-bonus docker-clean
