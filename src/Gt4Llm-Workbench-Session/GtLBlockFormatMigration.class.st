"
I am a migration step given as a block of the dictionary and the context: for a step of a few lines (the agent folder manifest's), for formats of client packages and for examples.
"
Class {
	#name : 'GtLBlockFormatMigration',
	#superclass : 'GtLFormatMigration',
	#instVars : [
		'fromVersion',
		'description',
		'block'
	],
	#category : 'Gt4Llm-Workbench-Session-Persistence',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Persistence'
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
