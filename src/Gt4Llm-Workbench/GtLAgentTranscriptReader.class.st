"
I read an agent's JSONL transcript into a GtLAgentActivity incrementally: only the bytes appended since the last read, in bounded chunks, a partial last line kept as bytes until it is complete, and from the start again when the file got shorter. My subclasses know the agent's records (consumeRecord:into:): GtLClaudeTranscriptReader those of Claude Code, GtLCodexTranscriptReader the rollouts of Codex.
"
Class {
	#name : 'GtLAgentTranscriptReader',
	#superclass : 'Object',
	#instVars : [
		'file',
		'offset',
		'partialLine',
		'fileSize',
		'fileModification',
		'chunkSize',
		'chunksRead',
		'firstBytes'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLAgentTranscriptReader class >> firstBytesSize [
	"How many of the first bytes the reader keeps to notice a file replaced by another one, longer than the bytes it read."

	^ 1024
]

{ #category : 'instance creation' }
GtLAgentTranscriptReader class >> on: aFile [
	^ self new setFile: aFile
]

{ #category : 'accessing' }
GtLAgentTranscriptReader >> chunkSize: anInteger [
	chunkSize := anInteger
]

{ #category : 'accessing' }
GtLAgentTranscriptReader >> chunksRead [
	^ chunksRead
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> consumeLine: theBytes into: anActivity [
	| aRecord |
	theBytes isEmpty ifTrue: [ ^ self ].
	aRecord := [ GtLAtomicFile jsonFromString: theBytes utf8Decoded ]
			on: Error
			do: [ :anError | ^ anActivity noteMalformedLine ].
	aRecord isDictionary ifTrue: [ self consumeRecord: aRecord into: anActivity ]
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> consumeLinesIn: theBytes into: anActivity [
	"The last line may be incomplete: it is kept as bytes so a UTF-8 character is never split."

	| aStart anEnd |
	aStart := 1.
	[ (anEnd := theBytes indexOf: 10 startingAt: aStart) > 0 ]
		whileTrue: [ self consumeLine: (theBytes copyFrom: aStart to: anEnd - 1) into: anActivity.
			aStart := anEnd + 1 ].
	partialLine := theBytes copyFrom: aStart to: theBytes size
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> consumeRecord: aDictionary into: anActivity [
	"One JSON object of the transcript, in the agent's own format."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAgentTranscriptReader >> file [
	^ file
]

{ #category : 'gt-extensions' }
GtLAgentTranscriptReader >> gtReadingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Reading';
		priority: 10;
		question: 'Where in its file is this reader, what is left to read, is a torn last line waiting for its end, and has the file changed since it was read to its end?';
		items: [ {'File' -> file.
				'File size'
					-> (file exists ifTrue: [ file size ] ifFalse: [ 'the file does not exist' ]).
				'Offset' -> offset.
				'Remaining bytes' -> self remainingBytes.
				'Torn last line (bytes)' -> partialLine size.
				'Chunk size' -> chunkSize.
				'Chunks read' -> chunksRead.
				'Size and time at the end of the last full read'
					-> (fileSize
							ifNotNil: [ fileSize printString , ' bytes, ' , fileModification printString ]).
				'Changed since that read' -> self hasChanged} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 260;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLAgentTranscriptReader >> hasChanged [
	file exists ifFalse: [ ^ false ].
	^ file size ~= fileSize or: [ file modificationTime ~= fileModification ]
]

{ #category : 'testing' }
GtLAgentTranscriptReader >> isReplaced [
	"Whether the file no longer starts with the bytes I read first: another file took its place. A file written over with the same first bytes is not noticed."

	firstBytes ifNil: [ ^ false ].
	offset = 0 ifTrue: [ ^ false ].
	^ (file binaryReadStreamDo: [ :aStream | aStream next: firstBytes size ])
		~= firstBytes
]

{ #category : 'accessing' }
GtLAgentTranscriptReader >> offset [
	^ offset
]

{ #category : 'printing' }
GtLAgentTranscriptReader >> printOn: aStream [
	aStream
		nextPutAll: 'Transcript reader at ';
		print: offset;
		nextPutAll: ' of ';
		print: (fileSize ifNil: [ file exists ifTrue: [ file size ] ifFalse: [ 0 ] ]);
		nextPutAll: ' bytes, ';
		print: chunksRead;
		nextPutAll: ' chunks'
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> readChunkInto: anActivity upTo: aSize [
	| theBytes |
	theBytes := file
			binaryReadStreamDo: [ :aStream | 
				aStream position: offset.
				aStream next: (chunkSize min: aSize - offset) ].
	offset = 0
		ifTrue: [ firstBytes := theBytes first: (theBytes size min: self class firstBytesSize) ].
	offset := offset + theBytes size.
	chunksRead := chunksRead + 1.
	self consumeLinesIn: partialLine , theBytes into: anActivity
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> readInto: anActivity [
	"Reads all the bytes appended since the last call, in bounded chunks. Answers whether anything was read."

	^ self readInto: anActivity maxChunks: SmallInteger maxVal
]

{ #category : 'reading' }
GtLAgentTranscriptReader >> readInto: anActivity maxChunks: aCount [
	"Reads at most aCount chunks of the bytes appended since the last call and yields after each: the rest waits for the next call. A shorter file, or one that no longer starts with the bytes read first, is read again from its start. Answers whether anything was read: bytes, or the file again from its start; a file that was only touched is not read."

	| aSize theChunks isReadAgain |
	self hasChanged ifFalse: [ ^ false ].
	aSize := file size.
	isReadAgain := aSize < offset or: [ self isReplaced ].
	isReadAgain
		ifTrue: [ self reset.
			anActivity reset ].
	theChunks := 0.
	[ offset < aSize and: [ theChunks < aCount ] ]
		whileTrue: [ self readChunkInto: anActivity upTo: aSize.
			theChunks := theChunks + 1.
			Processor yield ].
	offset >= aSize
		ifTrue: [ fileSize := aSize.
			fileModification := file modificationTime ].
	^ isReadAgain or: [ theChunks > 0 ]
]

{ #category : 'accessing' }
GtLAgentTranscriptReader >> remainingBytes [
	file exists ifFalse: [ ^ 0 ].
	^ file size - offset max: 0
]

{ #category : 'initialization' }
GtLAgentTranscriptReader >> reset [
	offset := 0.
	partialLine := ByteArray new.
	firstBytes := nil.
	fileSize := nil.
	fileModification := nil.
	chunksRead := 0
]

{ #category : 'initialization' }
GtLAgentTranscriptReader >> setFile: aFile [
	file := aFile.
	chunkSize := 4 * 1024 * 1024.
	self reset
]
