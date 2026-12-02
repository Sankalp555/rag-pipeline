from app.services.document_processor import load_documents, chunk_documents
from app.services.openai_service import get_embeddings
import json

def main():
    kb_path = "app/knowledge_base"
    
    # 1. Load
    print("--- 1. Loading Documents ---")
    docs = load_documents(kb_path)
    
    # 2. Chunk
    print("\n--- 2. Chunking Documents ---")
    chunks = chunk_documents(docs)
    print(f"Total chunks: {len(chunks)}")
    
    # 3. Embed
    print("\n--- 3. Generating Embeddings (calling OpenAI) ---")
    # We'll just embed the first 2 chunks to save credits and keep output clean
    sample_texts = [c["content"] for c in chunks[:2]]
    
    vectors = get_embeddings(sample_texts)
    
    print(f"Successfully generated {len(vectors)} vectors.")
    
    if vectors:
        first_vector = vectors[0]
        print("\n--- Vector Inspection ---")
        print(f"Vector dimensions: {len(first_vector)}")
        print(f"First 5 numbers of the first vector: {first_vector[:5]}")
        print("\nNote: Each vector is a list of 1536 floating-point numbers.")
        print("These numbers represent the 'meaning' of your text in a high-dimensional space.")

if __name__ == "__main__":
    main()
