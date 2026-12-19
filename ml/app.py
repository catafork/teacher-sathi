import joblib
from sklearn.datasets import load_iris


def main():
    model = joblib.load("model.pkl")
    iris = load_iris()

    print("Enter flower measurements:")
    sepal_length = float(input("Sepal length (cm): "))
    sepal_width = float(input("Sepal width (cm): "))
    petal_length = float(input("Petal length (cm): "))
    petal_width = float(input("Petal width (cm): "))

    sample = [[sepal_length, sepal_width, petal_length, petal_width]]
    prediction = model.predict(sample)[0]

    print(f"\nPredicted flower: {iris.target_names[prediction]}")


if __name__ == "__main__":
    main()