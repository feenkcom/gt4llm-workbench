"
I am an example record whose type has a later version, to show how a typed record evolves.

My type is example.copyFile at version 2 ({{gtMethod:GtLExampleCopyAction class>>#jsonTypeVersion}}); a record of my older type name example.copy is read as me ({{gtMethod:GtLExampleCopyAction class>>#jsonTypeAliases}}), and a record of version 1, whose source key was named from, is migrated ({{gtMethod:GtLExampleCopyAction class>>#jsonTypeMigrations}}). My parameter named version is a parameter like any other, since the version of a record is its typeVersion key. I do nothing when I run.

{{gtMethod:GtLOperationPlanExamples>>#recordsAreTypedPerRoleWithTypeVersionsMigrationsAndAliases}} and {{gtMethod:GtLOperationPlanExamples>>#anUnknownKeyOfARecordIsKept}} use me.
"
Class {
	#name : 'GtLExampleCopyAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleCopyAction class >> jsonType [
	^ 'example.copyFile'
]

{ #category : 'declaring' }
GtLExampleCopyAction class >> jsonTypeAliases [
	^ #('example.copy')
]

{ #category : 'declaring' }
GtLExampleCopyAction class >> jsonTypeMigrations [
	^ {GtLBlockFormatMigration
			from: 1
			description: 'the source key is named source'
			do: [ :aDictionary :aContext | 
				(aDictionary includesKey: 'from')
					ifTrue: [ aDictionary
							at: 'source' put: (aDictionary at: 'from');
							removeKey: 'from' ].
				aDictionary ]}
]

{ #category : 'declaring' }
GtLExampleCopyAction class >> jsonTypeVersion [
	^ 2
]

{ #category : 'declaring' }
GtLExampleCopyAction class >> parameters [
	^ {GtLParameter named: #source kind: #string.
		GtLParameter named: #version kind: #string}
]

{ #category : 'accessing' }
GtLExampleCopyAction >> label [
	^ 'Copy ' , (self at: #source) , ' (' , (self at: #version) , ')'
]

{ #category : 'running' }
GtLExampleCopyAction >> performIn: aStep [
]
