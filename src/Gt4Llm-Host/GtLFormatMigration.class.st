"
I am one step of a file format: I rewrite a dictionary of my version into the next one.

I work on JSON values only (dictionaries, arrays, strings, numbers), never on model objects, and on a copy of what was parsed ({{gtMethod:GtLFormatMigration>>#migrate:in:}}). The context is what the file's reader knows besides the dictionary, such as the folder of the file. A subclass gives its fromVersion, a description that the Migrations view of its {{gtClass:GtLFileFormat}} shows, and migrate:in:; {{gtClass:GtLBlockFormatMigration}} takes a block instead.
"
Class {
	#name : 'GtLFormatMigration',
	#superclass : 'Object',
	#category : 'Gt4Llm-Host-Formats',
	#package : 'Gt4Llm-Host',
	#tag : 'Formats'
}

{ #category : 'accessing' }
GtLFormatMigration >> description [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLFormatMigration >> fromVersion [
	^ self subclassResponsibility
]

{ #category : 'migrating' }
GtLFormatMigration >> migrate: aDictionary in: aContext [
	"Answers the dictionary in the next version; aDictionary is a copy of the file's that this step may change."

	^ self subclassResponsibility
]

{ #category : 'printing' }
GtLFormatMigration >> printOn: aStream [
	aStream
		print: self fromVersion;
		nextPutAll: ' → ';
		print: self toVersion;
		nextPutAll: ' (';
		nextPutAll: self description;
		nextPutAll: ')'
]

{ #category : 'accessing' }
GtLFormatMigration >> toVersion [
	^ self fromVersion + 1
]
