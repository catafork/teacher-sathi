import os
import unittest
import joblib
from sklearn.datasets import load_iris


class TestModel(unittest.TestCase):
    def setUp(self):
        self.model_path = "model.pkl"
        self.assertTrue(os.path.exists(self.model_path), "Run train.py first to create model.pkl")
        self.model = joblib.load(self.model_path)
        self.iris = load_iris()

    def test_prediction_shape(self):
        sample = [[5.1, 3.5, 1.4, 0.2]]
        prediction = self.model.predict(sample)
        self.assertEqual(len(prediction), 1)

    def test_setosa_prediction(self):
        sample = [[5.1, 3.5, 1.4, 0.2]]
        prediction = self.model.predict(sample)[0]
        self.assertEqual(self.iris.target_names[prediction], "setosa")


if __name__ == "__main__":
    unittest.main()