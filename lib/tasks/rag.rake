namespace :rag do
  desc "Test document loading and chunking"
  task test_chunk: :environment do
    puts "--- 1. Loading Documents ---"
    docs = Rag::IngestionService.load_documents
    puts "Loaded #{docs.length} documents."

    puts "\n--- 2. Chunking Documents (Paragraph-based) ---"
    chunks = Rag::IngestionService.chunk_documents(docs)
    puts "Total chunks created: #{chunks.length}"

    puts "\n--- Inspection: First 3 Chunks ---"
    chunks.first(3).each_with_index do |chunk, i|
      puts "\nChunk #{i + 1} [Source: #{chunk[:metadata][:source]}, Index: #{chunk[:metadata][:chunk_index]}]:"
      puts "Text: #{chunk[:content]}"
      puts "-" * 30
    end
  end

  desc "Test document embeddings"
  task test_embeddings: :environment do
    puts "--- 1. Loading and Chunking ---"
    docs = Rag::IngestionService.load_documents
    chunks = Rag::IngestionService.chunk_documents(docs)
    
    # We'll just try to embed the first 2 chunks to check the connection
    sample_texts = chunks.first(2).map { |c| c[:content] }
    
    puts "\n--- 2. Calling OpenAI for Embeddings ---"
    service = Rag::OpenaiService.new
    vectors = service.get_embeddings(sample_texts)
    
    if vectors.any?
      puts "Successfully generated #{vectors.length} vectors."
      puts "Vector dimensions: #{vectors.first.length}"
      puts "First 5 numbers of Vector 1: #{vectors.first.first(5).inspect}"
    else
      puts "Failed to generate vectors. Check the error message above."
    end
  end

  desc "Sync Knowledge Base to Qdrant"
  task sync: :environment do
    puts "--- 1. Processing Documents ---"
    docs = Rag::IngestionService.load_documents
    chunks = Rag::IngestionService.chunk_documents(docs)
    
    puts "\n--- 2. Generating Embeddings for all #{chunks.length} chunks ---"
    openai = Rag::OpenaiService.new
    # We send all chunks at once to OpenAI
    all_texts = chunks.map { |c| c[:content] }
    vectors = openai.get_embeddings(all_texts)
    
    if vectors.empty?
      puts "Error: No vectors generated. Stopping."
      next
    end

    puts "\n--- 3. Storing in Qdrant ---"
    qdrant = Rag::QdrantService.new
    
    # First, we create the collection (Safe to run multiple times, though it might error if exists)
    qdrant.create_collection
    
    # Then we upload
    qdrant.upsert_points(chunks, vectors)
    
    puts "\n--- Sync Complete! ---"
    puts "Your knowledge base is now live in Qdrant Cloud."
  end
end
