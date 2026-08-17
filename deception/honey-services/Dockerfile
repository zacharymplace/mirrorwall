FROM python:3.12-alpine

WORKDIR /app

COPY server.py ./
COPY pages/ ./pages/

ENTRYPOINT ["python3", "server.py"]
