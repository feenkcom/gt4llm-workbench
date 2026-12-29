"
I am an example record with a parameter named version, to show that the version of a typed record is its typeVersion key and not one of its parameters.

My type is example.copyFile at version 1; a record of a newer type version reads unresolved. I do nothing when I run.

{{gtMethod:GtLOperationPlanExamples>>#recordsAreTypedPerRoleWithTypeVersions}} and {{gtMethod:GtLOperationPlanExamples>>#anUnknownKeyOfARecordIsKept}} use me.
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
GtLExampleCopyAction class >> parameters [
	^ {GtLActionParameter named: #source kind: #string.
		GtLActionParameter named: #version kind: #string}
]

{ #category : 'accessing' }
GtLExampleCopyAction >> label [
	^ 'Copy ' , (self at: #source) , ' (' , (self at: #version) , ')'
]

{ #category : 'running' }
GtLExampleCopyAction >> performIn: aContext [
	
]
