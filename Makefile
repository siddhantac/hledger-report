data:
	./hledger-charts

clean:
	rm -f charts/*/*.csv

serve:
	python3 -m http.server

.PHONY: data clean serve
