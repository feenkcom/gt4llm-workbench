"
I am `settings.json` of a workbench root: I read it into {{gtClass:GtLWorkbenchSettings}} and write them back, and I keep what the read found.

A value of the file that its type refuses leaves that setting at its default, and the Settings view says why ({{gtMethod:GtLWorkbenchSettingsFile>>#refusedValueOf:}}) until the file is written: a write puts a value of every setting in it, so it forgets every refusal ({{gtMethod:GtLWorkbenchSettingsFile>>#write:}}); a write the file system refuses is answered with the reason, like a file that is never written over, and changes nothing. A file that cannot be read gives the default settings and a problem the workbench shows ({{gtMethod:GtLWorkbenchSettingsFile>>#read}}); neither such a file nor one a newer workbench wrote is ever written over ({{gtMethod:GtLWorkbenchSettingsFile>>#readProblem}}). The workbench reads me at activation ({{gtMethod:GtLWorkbench>>#readSettings}}) and writes through me ({{gtMethod:GtLWorkbench>>#saveSettings}}, {{gtMethod:GtLWorkbench>>#writeSettings:}}). My File view says what was read.
"
Class {
	#name : 'GtLWorkbenchSettingsFile',
	#superclass : 'Object',
	#instVars : [
		'jsonFile',
		'reading',
		'refusedValues',
		'unreadableProblem'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchSettingsFile class >> on: aFileReference [
	^ self new
		setJsonFile: (GtLJsonFile on: aFileReference format: GtLWorkbenchSettings jsonFormat)
]

{ #category : 'accessing' }
GtLWorkbenchSettingsFile >> file [
	^ jsonFile file
]

{ #category : 'gt-extensions' }
GtLWorkbenchSettingsFile >> gtFileFor: aView [
	<gtView>
	^ aView columnedList
		title: 'File';
		priority: 10;
		question: 'Which settings.json is this, of which version, may it be written, and which of its values were not taken?';
		items: [ {'File' -> self file fullName.
				'Version read'
					-> (reading
							ifNil: [ 'none (not read or written yet)' ]
							ifNotNil: [ :aReading | aReading fileVersion printString ]).
				'Written'
					-> (self readProblem
							ifNil: [ 'yes' ]
							ifNotNil: [ :aProblem | 'never: ' , aProblem ])}
				, (refusedValues associations
						collect: [ :each | ('Refused ' , each key) -> each value ]) ];
		column: 'Property'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each key = 'File' ifTrue: [ self file ] ifFalse: [ each value ] ]
]

{ #category : 'initialization' }
GtLWorkbenchSettingsFile >> initialize [
	super initialize.
	refusedValues := Dictionary new
]

{ #category : 'testing' }
GtLWorkbenchSettingsFile >> isWrittenByANewerWorkbench [
	^ reading notNil and: [ reading isNewer ]
]

{ #category : 'refused values' }
GtLWorkbenchSettingsFile >> noteRefusedValueOf: aKey because: aString [
	refusedValues at: aKey put: aString
]

{ #category : 'printing' }
GtLWorkbenchSettingsFile >> printOn: aStream [
	aStream nextPutAll: 'settings.json'.
	self readProblem
		ifNotNil: [ :aProblem | 
			aStream
				nextPutAll: ' (not written: ';
				nextPutAll: aProblem;
				nextPut: $) ]
]

{ #category : 'reading' }
GtLWorkbenchSettingsFile >> read [
	"The settings of the file; the default settings when there is none, or when it cannot be read: then I am never written (readProblem) and my problem says what is wrong with the file and how to repair it."

	self file exists ifFalse: [ ^ GtLWorkbenchSettings new ].
	^ [ self settingsOf: jsonFile read ]
		on: Error
		do: [ :anError | 
			unreadableProblem := 'settings.json ' , (self whyItCannotBeRead: anError)
					, ': the workbench uses the default settings and never writes over the file; correct or remove '
					, self file fullName , ', then disable and enable the workbench'.
			GtLWorkbenchSettings new ]
]

{ #category : 'accessing' }
GtLWorkbenchSettingsFile >> readProblem [
	"Why the settings must not be written to the file, or nil: it could not be read, or a newer workbench wrote it."

	^ unreadableProblem
		ifNil: [ reading ifNotNil: [ :aReading | aReading readOnlyProblem ] ]
]

{ #category : 'accessing' }
GtLWorkbenchSettingsFile >> reading [
	"How the file was read last (its version), or nil while it was never read or written."

	^ reading
]

{ #category : 'refused values' }
GtLWorkbenchSettingsFile >> refusedValueOf: aKey [
	"Why the value of the file for that setting was not taken, or nil."

	^ refusedValues at: aKey ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLWorkbenchSettingsFile >> setJsonFile: aJsonFile [
	jsonFile := aJsonFile
]

{ #category : 'reading' }
GtLWorkbenchSettingsFile >> settingsOf: aFormatReading [
	| aSettings |
	reading := aFormatReading.
	aSettings := GtLWorkbenchSettings new.
	GtLWorkbenchSettings all
		do: [ :each | 
			each
				read: aFormatReading dictionary
				into: aSettings
				noting: self ].
	aSettings keepUnknownKeysOf: aFormatReading dictionary.
	^ aSettings
]

{ #category : 'reading' }
GtLWorkbenchSettingsFile >> settingsOfDictionary: aDictionary [
	"The settings a settings.json with that content gives, as read gives them."

	^ self settingsOf: (GtLWorkbenchSettings jsonFormat read: aDictionary)
]

{ #category : 'reading' }
GtLWorkbenchSettingsFile >> whyItCannotBeRead: anError [
	"What is wrong with settings.json, in words: the error of its reading says it only of a JSON object its format refuses."

	| aFile aContents aJson |
	aFile := self file.
	aFile isDirectory ifTrue: [ ^ 'is a folder, not a file' ].
	aFile isReadable
		ifFalse: [ ^ 'cannot be read: this account has no permission to read it' ].
	aContents := [ aFile contents ]
			on: Error
			do: [ :aReadError | ^ 'is not UTF-8 text' ].
	aContents trimBoth isEmpty ifTrue: [ ^ 'is empty' ].
	aJson := [ GtLCanonicalJson read: aContents ]
			on: Error
			do: [ :aParseError | ^ 'is not JSON (' , anError messageText asString , ')' ].
	aJson isDictionary ifFalse: [ ^ 'is not a JSON object' ].
	^ 'cannot be read (' , anError messageText asString , ')'
]

{ #category : 'writing' }
GtLWorkbenchSettingsFile >> write: aSettings [
	"Answers why the file is not written, or nil: never over a file that could not be read or that a newer workbench wrote, and a write the file system refuses is answered too. A written file holds a value of every setting, so no value the read refused is left in it and the refusals are forgotten."

	self readProblem ifNotNil: [ :aProblem | ^ aProblem ].
	jsonFile reading: reading.
	[ jsonFile write: aSettings asDictionary ]
		on: Error
		do: [ :anError | ^ 'settings.json could not be written: ' , anError description ].
	reading := jsonFile reading.
	refusedValues removeAll.
	^ nil
]
