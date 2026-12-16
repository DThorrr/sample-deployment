FROM python:3.12-slim-bullseye
RUN python -m pip install --upgrade pip && pip install flask
WORKDIR /home/sample_app
COPY ./static /home/sample_app/static
COPY ./templates /home/sample_app/templates
COPY sample_app.py /home/sample_app/
EXPOSE 5050
CMD ["python", "sample_app.py"]
