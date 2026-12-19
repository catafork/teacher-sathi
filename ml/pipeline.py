from sklearn.datasets import load_iris
from sklearn.model_selection import train_test_split
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import accuracy_score
import joblib


def run_pipeline():
    print("1. Loading dataset...")
    iris = load_iris()
    X_train, X_test, y_train, y_test = train_test_split(
        iris.data, iris.target, test_size=0.2, random_state=42
    )

    print("2. Training model...")
    model = RandomForestClassifier(n_estimators=100, random_state=42)
    model.fit(X_train, y_train)

    print("3. Evaluating model...")
    predictions = model.predict(X_test)
    accuracy = accuracy_score(y_test, predictions)
    print(f"   Accuracy: {accuracy * 100:.2f}%")

    print("4. Saving model to model.pkl...")
    joblib.dump(model, "model.pkl")

    print("5. Sample prediction:")
    sample = [[5.1, 3.5, 1.4, 0.2]]
    pred = model.predict(sample)[0]
    print(f"   Predicted class: {iris.target_names[pred]}")

    print("Pipeline complete!")


if __name__ == "__main__":
    run_pipeline()