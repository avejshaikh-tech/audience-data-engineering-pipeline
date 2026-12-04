FROM python:3.13-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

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
