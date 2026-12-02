module Rag
  class IngestionService
    KNOWLEDGE_BASE_PATH = Rails.root.join("lib", "knowledge_base")

    def self.load_documents
      documents = []

      Dir.glob(File.join(KNOWLEDGE_BASE_PATH, "*.txt")).each do |file_path|
        begin
          content = File.read(file_path)
          filename = File.basename(file_path)

          documents << {
            content: content,
            metadata: { source: filename }
          }
        rescue StandardError => e
          Rails.logger.error "Error loading #{file_path}: #{e.message}"
        end
      end

      documents
    end

    def self.chunk_documents(documents)
      # flat_map is perfect here: it takes 3 docs and returns 1 flat list of 9 chunks
      documents.flat_map do |doc|
        # Split by double newline and remove empty strings
        paragraphs = doc[:content].split("\n\n").map(&:strip).reject(&:empty?)

        paragraphs.each_with_index.map do |paragraph, index|
          {
            content: paragraph,
            metadata: doc[:metadata].merge(chunk_index: index)
          }
        end
      end
    end
  end
end
