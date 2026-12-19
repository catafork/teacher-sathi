import joblib
from sklearn.datasets import load_iris


def main():
    model = joblib.load("model.pkl")
    iris = load_iris()

    # Sample input: one flower's measurements
    sample = [[5.1, 3.5, 1.4, 0.2]]
    prediction = model.predict(sample)[0]

    print(f"Predicted class: {iris.target_names[prediction]}")


if __name__ == "__main__":
    main()