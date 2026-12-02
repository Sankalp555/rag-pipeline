require "faraday"
require "json"

module Rag
  class OpenaiService
    BASE_URL = "https://api.openai.com/v1"

    def initialize
      @api_key = ENV.fetch("OPENAI_API_KEY")
      @conn = Faraday.new(url: BASE_URL) do |f|
        f.request :json
        f.response :json
        f.headers["Authorization"] = "Bearer #{@api_key}"
      end
    end

    def get_embeddings(texts, model: "text-embedding-3-small")
      response = @conn.post("embeddings") do |req|
        req.body = {
          input: texts,
          model: model
        }
      end

      if response.success?
        # Extract the actual vector array from the response
        response.body["data"].map { |item| item["embedding"] }
      else
        puts "OpenAI Error: #{response.body}"
        []
      end
    rescue StandardError => e
      puts "Request Error: #{e.message}"
      []
    end

    # Helper for a single string (like a user query)
    def get_embedding(text)
      get_embeddings([text]).first
    end

    def chat(prompt, model: "gpt-4o-mini")
      response = @conn.post("chat/completions") do |req|
        req.body = {
          model: model,
          messages: [
            { role: "system", content: "You are a helpful assistant that answers questions based strictly on the provided context." },
            { role: "user", content: prompt }
          ],
          temperature: 0 # We want factual, consistent answers
        }
      end

      if response.success?
        response.body["choices"].first["message"]["content"]
      else
        puts "OpenAI Chat Error: #{response.body}"
        "I'm sorry, I encountered an error while generating the answer."
      end
    rescue StandardError => e
      puts "Chat Request Error: #{e.message}"
      "I'm sorry, something went wrong."
    end
  end
end
