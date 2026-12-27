"
I am a migration step given as a block of the dictionary and the context.

I suit a step of a few lines, the formats of a consumer and examples: {{gtMethod:GtLBlockFormatMigration class>>#from:description:do:}} makes me from the version I migrate from, a description and the block.
"
Class {
	#name : 'GtLBlockFormatMigration',
	#superclass : 'GtLFormatMigration',
	#instVars : [
		'fromVersion',
		'description',
		'block'
	],
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'instance creation' }
GtLBlockFormatMigration class >> from: anInteger description: aString do: aBlock [
	^ self new
		setFrom: anInteger
		description: aString
		block: aBlock
]

{ #category : 'accessing' }
GtLBlockFormatMigration >> description [
	^ description
]

{ #category : 'accessing' }
GtLBlockFormatMigration >> fromVersion [
	^ fromVersion
]

{ #category : 'migrating' }
GtLBlockFormatMigration >> migrate: aDictionary in: aContext [
	^ block value: aDictionary value: aContext
]

{ #category : 'initialization' }
GtLBlockFormatMigration >> setFrom: anInteger description: aString block: aBlock [
	fromVersion := anInteger.
	description := aString.
	block := aBlock
]
