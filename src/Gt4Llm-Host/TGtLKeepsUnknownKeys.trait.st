"
I keep the keys of a persisted record that its writer does not write, so that they survive a read and a write.

Such a key comes from a newer program or from a consumer. A class that uses me implements {{gtMethod:TGtLKeepsUnknownKeys>>#writtenDictionary}}, the record as its own writer writes it. Its reader ends with {{gtMethod:TGtLKeepsUnknownKeys>>#keepUnknownKeysOf:}}, and its writer answers withUnknownKeys: of its written dictionary, which adds the kept keys after its own ({{gtClass:GtLPersistedKeys}}). Keys the reader takes and the writer never writes are named in keysReadButNotWritten, so they are not kept as unknown. {{gtClass:GtLProcessIdentity}} is such a record.
"
Trait {
	#name : 'TGtLKeepsUnknownKeys',
	#instVars : [
		'unknownKeys'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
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
