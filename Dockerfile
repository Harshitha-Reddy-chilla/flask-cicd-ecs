# Start from a small, official Python image
FROM python:3.12-slim

# Set the working directory inside the container
WORKDIR /app

# Copy just the requirements file first (this lets Docker cache the
# pip install step separately from your app code — if only app.py
# changes later, Docker won't need to reinstall dependencies)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Now copy the rest of the app
COPY app.py .

# Document which port the app listens on (informational — doesn't
# actually publish the port, that happens at `docker run` time)
EXPOSE 5000

# The command that runs when the container starts
CMD ["python", "app.py"]
