# API response matrix

| Request | Anonymous | User | Admin |
|---|---:|---:|---:|
| `GET /categories` | `200` | `200` | `200` |
| `POST/PUT/DELETE /categories` | `404` | `404` | `404` |
| `GET /books` | `401` | `200` | `200` |
| `POST /books` | `401` | `403` | `201` |
| `PUT /books/:id` | `401` | `403` | `200` |
| `DELETE /books/:id` | `401` | `403` | `204` |

**Note:** The `/categories` routes do not exist.