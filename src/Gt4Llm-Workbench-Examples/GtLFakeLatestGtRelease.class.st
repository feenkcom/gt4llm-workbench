"
I am the latest GT release of the examples' fake system: a fixed tag that is never looked up.

I stand for the {{gtClass:GtLLatestGtRelease}}. I answer {{gtMethod:GtLFakeLatestGtRelease class>>#fixedTag}} as if a look-up had found it, and no look-up is ever due, so what an example shows does not change with GT's releases, with its clock or with the network. {{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}} puts me in its system. An example whose subject is the look-up puts a real one there, whose curl the fake processes play ({{gtClass:GtLLatestGtReleaseExamples}}).
"
Class {
	#name : 'GtLFakeLatestGtRelease',
	#superclass : 'GtLLatestGtRelease',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'constants' }
GtLFakeLatestGtRelease class >> fixedTag [
	^ 'v1.1.721'
]

{ #category : 'testing' }
GtLFakeLatestGtRelease >> isRefreshDue [
	^ false
]

{ #category : 'initialization' }
GtLFakeLatestGtRelease >> setSystem: aWorkbenchSystem [
	super setSystem: aWorkbenchSystem.
	self noteFetched: self class fixedTag
]
