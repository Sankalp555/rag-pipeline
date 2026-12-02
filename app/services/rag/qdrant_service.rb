require "faraday"
require "json"

module Rag
  class QdrantService
    COLLECTION_NAME = "rag_documents"
    # OpenAI text-embedding-3-small dimensions
    VECTOR_SIZE = 1536

    def initialize
      @url = ENV.fetch("QDRANT_URL")
      @api_key = ENV.fetch("QDRANT_API_KEY")
      
      @conn = Faraday.new(url: @url) do |f|
        f.request :json
        f.response :json
        f.headers["api-key"] = @api_key
      end
    end

    # 1. Create the collection (the "Table")
    def create_collection
      puts "Creating Qdrant collection: #{COLLECTION_NAME}..."
      
      response = @conn.put("/collections/#{COLLECTION_NAME}") do |req|
        req.body = {
          vectors: {
            size: VECTOR_SIZE,
            distance: "Cosine" # The standard for text similarity
          }
        }
      end

      if response.success?
        puts "Collection created successfully!"
      else
        puts "Qdrant Error (Create): #{response.body}"
      end
    end

    # 2. Store the chunks (the "Rows")
    def upsert_points(chunks, vectors)
      puts "Uploading #{chunks.length} points to Qdrant..."
      
      # We combine the chunks and vectors into "Points"
      points = chunks.each_with_index.map do |chunk, i|
        {
          id: i, # In a real app, you might use a UUID
          vector: vectors[i],
          payload: {
            content: chunk[:content],
            source: chunk[:metadata][:source],
            chunk_index: chunk[:metadata][:chunk_index]
          }
        }
      end

      response = @conn.put("/collections/#{COLLECTION_NAME}/points") do |req|
        req.body = { points: points }
      end

      if response.success?
        puts "Successfully stored #{chunks.length} points in Qdrant!"
      else
        puts "Qdrant Error (Upsert): #{response.body}"
      end
    end
    
    # 3. Utility to check if the collection exists
    def collection_info
      @conn.get("/collections/#{COLLECTION_NAME}").body
    end

    # 4. Search for similar vectors
    def search(query_vector, limit: 3)
      response = @conn.post("/collections/#{COLLECTION_NAME}/points/search") do |req|
        req.body = {
          vector: query_vector,
          limit: limit,
          with_payload: true # We need the actual text back!
        }
      end

      if response.success?
        # Transform the Qdrant response into a simpler Ruby array
        response.body["result"].map do |hit|
          {
            content: hit["payload"]["content"],
            source: hit["payload"]["source"],
            chunk_index: hit["payload"]["chunk_index"], # Add this line!
            score: hit["score"]
          }
        end
      else
        puts "Qdrant Search Error: #{response.body}"
        []
      end
    end
  end
end
