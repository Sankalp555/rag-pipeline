class QuestionsController < ApplicationController
  def index
    @question = params[:question]
    @answer = params[:answer]
    @chunks = params[:chunks] ? JSON.parse(params[:chunks]) : []
  end

  def create
    question = params[:question]
    
    # --- STAGE 7: Generate Query Embedding ---
    openai = Rag::OpenaiService.new
    query_vector = openai.get_embedding(question)
    
    # --- STAGE 8: Retrieve Relevant Chunks ---
    qdrant = Rag::QdrantService.new
    hits = qdrant.search(query_vector, limit: 3)
    
    # --- STAGE 9: Construct the RAG Prompt ---
    # We build a structured "Reference Library" for the AI
    context_entries = hits.map do |hit|
      # We add + 1 to make the index human-readable (1, 2, 3...)
      display_index = (hit[:chunk_index] || 0) + 1
      "SOURCE: #{hit[:source]}\nPARAGRAPH: #{display_index}\nCONTENT: #{hit[:content]}"
    end
    context_block = context_entries.join("\n\n---\n\n")
    prompt = <<~PROMPT
      You are an expert researcher. Use the following pieces of context to answer the question at the end.
      
      RULES:
      1. Use ONLY the provided context. Do not use outside knowledge.
      2. Always cite the SOURCE filename and PARAGRAPH number in your answer. If the answer present in multiple paragraphs then give multiple PARAGRAPH numbers. example :- reference paragraph 1 and 2.
      3. If the answer is not in the context, say "I'm sorry, I don't have enough information in my knowledge base to answer that."

      CONTEXT:
      #{context_block}
      
      QUESTION: #{question}
      
      ANSWER:
    PROMPT
    # --- STAGE 10: Generate Final LLM Response ---
    final_answer = openai.chat(prompt)
    
    redirect_to root_path(
      question: question, 
      answer: final_answer, 
      chunks: hits.to_json
    )
  end
end
