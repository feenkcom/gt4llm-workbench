"
I keep the keys of a persisted record that its writer does not write, so that a key of a newer workbench or of a client survives a read and a write. The known keys are the keys the record's own writer writes (writtenDictionary), so no list is kept by hand. A reader ends with keepUnknownKeysOf:, and the writer answers withUnknownKeys: of its writtenDictionary, which adds the kept keys after its own and never over one of them.
"
Trait {
	#name : 'TGtLKeepsUnknownKeys',
	#instVars : [
		'unknownKeys'
	],
	#category : 'Gt4Llm-Workbench-Session-Persistence',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Persistence'
}

{ #category : 'converting' }
TGtLKeepsUnknownKeys >> keepUnknownKeysOf: aDictionary [
	unknownKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: self writtenDictionary
			except: self keysReadButNotWritten
]

{ #category : 'converting' }
TGtLKeepsUnknownKeys >> keysReadButNotWritten [
	"Keys my reader takes that my writer never writes; they are not kept as unknown."

	^ #()
]

{ #category : 'accessing' }
TGtLKeepsUnknownKeys >> unknownKeys [
	"The keys of my record that my writer does not write, from a newer workbench or a client: written back as they were."

	^ unknownKeys ifNil: [ unknownKeys := OrderedDictionary new ]
]

{ #category : 'converting' }
TGtLKeepsUnknownKeys >> withUnknownKeys: aDictionary [
	^ GtLPersistedKeys add: self unknownKeys to: aDictionary
]

{ #category : 'converting' }
TGtLKeepsUnknownKeys >> writtenDictionary [
	"My record as my own writer writes it, without the unknown keys I keep."

	^ self explicitRequirement
]
