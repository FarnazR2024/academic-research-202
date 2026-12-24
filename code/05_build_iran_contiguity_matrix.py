import geopandas as gpd
import pandas as pd
from pathlib import Path
import urllib.request

url = "https://raw.githubusercontent.com/ssepehrnoush/Iran-geojson-map-boundaries/master/ir_states_boundaries_coordinates.geojson"

Path("data").mkdir(exist_ok=True)

geo = "data/iran_provinces_boundaries.geojson"

urllib.request.urlretrieve(url, geo)

gdf = gpd.read_file(geo)

assert len(gdf) == 31, "تعداد استان‌ها باید 31 باشد"

names = gdf["name"].astype(str)
n = len(gdf)

W = pd.DataFrame(0, index=names, columns=names)

for i in range(n):
    for j in range(i + 1, n):
        if gdf.geometry.iloc[i].touches(gdf.geometry.iloc[j]):
            W.iloc[i, j] = 1
            W.iloc[j, i] = 1

assert (W.sum(axis=1) > 0).all()

W.to_csv("data/province_W_queen_binary.csv",
         encoding="utf-8-sig")

W_normalized = W.div(W.sum(axis=1), axis=0)

W_normalized.to_csv(
    "data/province_W_queen_rowstd.csv",
    encoding="utf-8-sig"
)

print("Contiguity matrix created successfully.")
