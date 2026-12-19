import joblib
from sklearn.datasets import load_iris
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix


def main():
    model = joblib.load("model.pkl")
    iris = load_iris()

    _, X_test, _, y_test = train_test_split(
        iris.data, iris.target, test_size=0.2, random_state=42
    )

    predictions = model.predict(X_test)

    print(f"Accuracy: {accuracy_score(y_test, predictions) * 100:.2f}%\n")
    print("Confusion Matrix:")
    print(confusion_matrix(y_test, predictions))
    print("\nClassification Report:")
    print(classification_report(y_test, predictions, target_names=iris.target_names))


if __name__ == "__main__":
    main()