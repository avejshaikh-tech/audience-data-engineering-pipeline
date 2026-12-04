FROM python:3.13-slim

WORKDIR /app

# Apply operating system security fixes released after the base image was built
RUN apt-get update \
    && apt-get upgrade -y \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
# pip is only needed at build time; removing it also removes its bundled libraries
RUN pip install --no-cache-dir -r requirements.txt \
    && pip uninstall -y pip

COPY run_pipeline.py .
COPY src/ src/
COPY data/raw/ data/raw/
COPY sql/ sql/

# Run as a non-root user that can write only the output folders
RUN useradd --create-home appuser \
    && mkdir -p logs data/processed \
    && chown -R appuser logs data/processed
USER appuser

CMD ["python", "run_pipeline.py"]
