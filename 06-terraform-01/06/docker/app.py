from flask import Flask
import os
import pymysql

app = Flask(__name__)

@app.route('/')
def index():
    try:
        connection = pymysql.connect(
            host=os.environ.get('DB_HOST', 'localhost'),
            user=os.environ.get('DB_USER', 'app'),
            password=os.environ.get('DB_PASSWORD', 'password123'),
            database=os.environ.get('DB_NAME', 'test'),
            charset='utf8mb4',
            cursorclass=pymysql.cursors.DictCursor
        )
        with connection.cursor() as cursor:
            cursor.execute("SELECT VERSION()")
            result = cursor.fetchone()
        connection.close()
        return f"Hello from Flask! MySQL version: {result['VERSION()']}"
    except Exception as e:
        return f"Hello from Flask! (DB connection error: {e})"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
