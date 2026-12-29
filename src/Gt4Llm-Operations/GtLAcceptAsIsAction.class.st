"
I am the one step of Accept as is, and I change nothing.

My record names the operation whose state is accepted and its label. My check always answers needed, so my step runs and the plan ends done, which repairs that operation. {{gtClass:GtLAcceptAsIsPlanner}} plans me.
"
Class {
	#name : 'GtLAcceptAsIsAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'declaring' }
GtLAcceptAsIsAction class >> jsonType [
	^ 'operation.acceptAsIs'
]

{ #category : 'declaring' }
GtLAcceptAsIsAction class >> parameters [
	^ {GtLActionParameter named: #operation kind: #string.
		GtLActionParameter named: #label kind: #string}
]

{ #category : 'running' }
GtLAcceptAsIsAction >> checkIn: aContext [
	^ GtLCheckResult needed: 'what it left is accepted as it is'
]

{ #category : 'accessing' }
GtLAcceptAsIsAction >> label [
	^ 'Leave what ' , (self at: #label) , ' left as it is'
]

{ #category : 'running' }
GtLAcceptAsIsAction >> performIn: aContext [
	
]
