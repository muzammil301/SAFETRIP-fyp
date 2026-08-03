import unittest
from unittest.mock import patch

from app.services.flight_service import IgnavError, search_airlines, search_flights


class FlightServiceTests(unittest.TestCase):
    def test_search_airlines_returns_sample_airlines(self):
        airlines = search_airlines("emir")

        self.assertTrue(airlines)
        self.assertTrue(any(airline["name"] == "Emirates" for airline in airlines))

    def test_search_flights_returns_no_results_when_ignav_fails(self):
        with patch("app.services.flight_service.search_ignav", side_effect=IgnavError("Ignav unavailable")):
            flights = search_flights("ISB", "LHR", "1 Week", limit=2)

        self.assertEqual(flights, [])


if __name__ == "__main__":
    unittest.main()
