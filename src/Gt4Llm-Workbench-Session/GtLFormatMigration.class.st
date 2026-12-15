"
I am one step of a GtLFileFormat: I rewrite a plain dictionary of my fromVersion into the next version. I work on JSON values only (dictionaries, arrays, strings, numbers), never on model objects, so the model reads the current format only.
The context is what the file's reader knows besides the dictionary, such as the directory of the file.
"
Class {
	#name : 'GtLFormatMigration',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Persistence',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Persistence'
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
