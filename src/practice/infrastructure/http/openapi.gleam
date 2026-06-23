pub fn spec() -> String {
  "
{
  \"openapi\": \"3.1.0\",
  \"info\": {
    \"title\": \"Honker Gateway Service\",
    \"version\": \"1.0.0\",
    \"description\": \"REST API for user storage on Honker with Single Table Design\"
  },
  \"paths\": {
    \"/health\": {
      \"get\": {
        \"summary\": \"Health check\",
        \"responses\": {
          \"200\": {
            \"description\": \"Service is healthy\",
            \"content\": {
              \"application/json\": {
                \"schema\": {
                  \"type\": \"object\",
                  \"properties\": {
                    \"status\": { \"type\": \"string\", \"example\": \"ok\" }
                  },
                  \"required\": [\"status\"]
                }
              }
            }
          }
        }
      }
    },
    \"/ready\": {
      \"get\": {
        \"summary\": \"Readiness check\",
        \"responses\": {
          \"200\": { \"description\": \"Service is ready\" },
          \"503\": { \"description\": \"Service is not ready\" }
        }
      }
    },
    \"/metrics\": {
      \"get\": {
        \"summary\": \"Prometheus metrics\",
        \"responses\": {
          \"200\": { \"description\": \"Prometheus exposition format\" }
        }
      }
    },
    \"/api/v1/users\": {
      \"get\": {
        \"summary\": \"List users by status\",
        \"parameters\": [
          {
            \"name\": \"status\",
            \"in\": \"query\",
            \"required\": true,
            \"schema\": { \"type\": \"string\", \"enum\": [\"active\", \"blocked\"] }
          }
        ],
        \"responses\": {
          \"200\": { \"description\": \"Users list\" }
        }
      },
      \"post\": {
        \"summary\": \"Create user\",
        \"requestBody\": {
          \"required\": true,
          \"content\": {
            \"application/json\": {
              \"schema\": {
                \"type\": \"object\",
                \"properties\": {
                  \"email\": { \"type\": \"string\", \"format\": \"email\" },
                  \"name\": { \"type\": \"string\" }
                },
                \"required\": [\"email\", \"name\"]
              }
            }
          }
        },
        \"responses\": {
          \"201\": { \"description\": \"User created\" }
        }
      }
    },
    \"/api/v1/users/{id}\": {
      \"get\": {
        \"summary\": \"Get user by id\",
        \"parameters\": [
          {
            \"name\": \"id\",
            \"in\": \"path\",
            \"required\": true,
            \"schema\": { \"type\": \"string\", \"format\": \"uuid\" }
          }
        ],
        \"responses\": {
          \"200\": { \"description\": \"User found\" },
          \"404\": { \"description\": \"User not found\" }
        }
      },
      \"put\": {
        \"summary\": \"Update user\",
        \"parameters\": [
          {
            \"name\": \"id\",
            \"in\": \"path\",
            \"required\": true,
            \"schema\": { \"type\": \"string\", \"format\": \"uuid\" }
          }
        ],
        \"requestBody\": {
          \"required\": true,
          \"content\": {
            \"application/json\": {
              \"schema\": {
                \"type\": \"object\",
                \"properties\": {
                  \"name\": { \"type\": \"string\" },
                  \"status\": { \"type\": \"string\", \"enum\": [\"active\", \"blocked\"] }
                }
              }
            }
          }
        },
        \"responses\": {
          \"200\": { \"description\": \"User updated\" }
        }
      },
      \"delete\": {
        \"summary\": \"Delete user\",
        \"parameters\": [
          {
            \"name\": \"id\",
            \"in\": \"path\",
            \"required\": true,
            \"schema\": { \"type\": \"string\", \"format\": \"uuid\" }
          }
        ],
        \"responses\": {
          \"204\": { \"description\": \"User deleted\" }
        }
      }
    },
    \"/api/v1/users/by-email/{email}\": {
      \"get\": {
        \"summary\": \"Get user by email\",
        \"parameters\": [
          {
            \"name\": \"email\",
            \"in\": \"path\",
            \"required\": true,
            \"schema\": { \"type\": \"string\", \"format\": \"email\" }
          }
        ],
        \"responses\": {
          \"200\": { \"description\": \"User found\" },
          \"404\": { \"description\": \"User not found\" }
        }
      }
    }
  },
  \"components\": {
    \"schemas\": {
      \"User\": {
        \"type\": \"object\",
        \"properties\": {
          \"id\": { \"type\": \"string\", \"format\": \"uuid\" },
          \"email\": { \"type\": \"string\", \"format\": \"email\" },
          \"name\": { \"type\": \"string\" },
          \"status\": { \"type\": \"string\", \"enum\": [\"active\", \"blocked\"] },
          \"created_at\": { \"type\": \"string\", \"format\": \"date-time\" },
          \"updated_at\": { \"type\": \"string\", \"format\": \"date-time\" }
        },
        \"required\": [\"id\", \"email\", \"name\", \"status\", \"created_at\", \"updated_at\"]
      }
    }
  }
}
"
}
