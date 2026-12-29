#Include 'totvs.ch'
#Include 'protheus.ch'

/** --------------------------------------------------------------------------------------------- */
/*/{Protheus.doc} DH00A01V
	Tela de Visualizar registro Z14
	@type  Function
	@author Wyllian Marquardt da Silva
	@since 09/04/2019
	@version version
	@param param, param_type, param_descr
	@return return, return_type, return_description
/*/
User Function CAOA2POV()
	Local nReg		:= 0

	DBSelectArea('Z14')
	Z14->(DBSetOrder(2))
	Z14->(DBGoTop())

	If Z14->( DBSeek(xFilial('Z14') + Z14->Z14_LC) )
		nReg := Z14->(Recno())

		FWExecView('Visualizacao','IDEIC08', 1, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe PO cadastrada para Visualização.')
	EndIf
Return

/** --------------------------------------------------------------------------------------------- */
/*/{Protheus.doc} DH00A01I
	Tela de inclusão registro Z14
	@type  Function
	@author Wyllian Marquardt da Silva
	@since 09/04/2019
	@version version
	@param param, param_type, param_descr
	@return return, return_type, return_description
/*/
User Function CAOA2POI()

	DBSelectArea('Z14')
	Z14->(DBSetOrder(2))
	Z14->(DBGoTop())

	If Z14->( DBSeek(xFilial('Z14') + Z14->Z14_LC) )
		MsgAlert('Já existe PO cadastrada para esta Carta de Crédito.')
	Else
		FWExecView('Inclusao','IDEIC08', 3, , { || lOk := .T., lOk } )
	EndIf
Return

/** ------------------------------------------------------------------------- */
/*/{Protheus.doc} DH00A01A
	Tela de Alteração Registro Z14
	@type  Function
	@author Wyllian Marquardt da Silva
	@since 09/04/2019
	@version version
	@param param, param_type, param_descr
	@return return, return_type, return_description
/*/
User Function CAOA2POA()
	Local nReg		:= 0

	DBSelectArea('Z14')
	Z14->(DBSetOrder(2))
	Z14->(DBGoTop())

	If Z14->( DBSeek(xFilial('Z14') + Z14->Z14_LC) )
		nReg := Z14->(Recno())

		FWExecView('Alteracao','IDEIC08', 4, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe PO cadastrada para Alteração.')
	EndIf
Return

/** ------------------------------------------------------------------------- */
/*/{Protheus.doc} DH00A01E
	Tela de Exclusão Registro Z14
	@type  Function
	@author Wyllian Marquardt da Silva
	@since 09/04/2019
	@version version
	@param param, param_type, param_descr
	@return return, return_type, return_description
/*/
User Function CAOA2POE()

	DBSelectArea('Z14')
	Z14->(DBSetOrder(2))
	Z14->(DBGoTop())

	If Z14->( DBSeek(xFilial('Z14') + Z14->Z14_LC) )
		FWExecView('Exclusao','IDEIC08', 5, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe PO cadastrada para Exclusão.')
	EndIf
Return
/** ------------------------------------------------------------------------- */

User Function CAOADESV()
	Local nReg		:= 0

	DBSelectArea('Z15')
	Z15->(DBSetOrder(2))
	Z15->(DBGoTop())

	If Z15->( DBSeek(xFilial('Z15') + Z15->Z15_LC) )
		nReg := Z15->(Recno())

		FWExecView('Visualizacao','EIC08D', 1, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOADESI()

	DBSelectArea('Z15')
	Z15->(DBSetOrder(2))
	Z15->(DBGoTop())

	If Z15->( DBSeek(xFilial('Z15') + Z15->Z15_LC) )
		MsgAlert('Já existe Carta de Crédito associada.')
	Else
		FWExecView('Inclusao','EIC08D', 3, , { || lOk := .T., lOk } )
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOADESA()
	Local nReg		:= 0

	DBSelectArea('Z15')
	Z15->(DBSetOrder(2))
	Z15->(DBGoTop())

	If Z15->( DBSeek(xFilial('Z15') + Z15->Z15_LC) )
		nReg := Z15->(Recno())

		FWExecView('Alteracao','EIC08D', 4, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOADESE()

	DBSelectArea('Z15')
	Z15->(DBSetOrder(2))
	Z15->(DBGoTop())

	If Z15->( DBSeek(xFilial('Z15') + Z15->Z15_LC) )
		FWExecView('Exclusao','EIC08D', 5, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOAPROV()
	Local nReg		:= 0

	DBSelectArea('Z16')
	Z16->(DBSetOrder(2))
	Z16->(DBGoTop())

	If Z16->( DBSeek(xFilial('Z16') + Z16->Z16_LC) )
		nReg := Z16->(Recno())

		FWExecView('Visualizacao','EIC08P', 1, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOAPROI()

	DBSelectArea('Z16')
	Z16->(DBSetOrder(2))
	Z16->(DBGoTop())

	If Z16->( DBSeek(xFilial('Z16') + Z16->Z16_LC) )
		MsgAlert('Já existe Carta de Crédito associada.')
	Else
		FWExecView('Inclusao','EIC08P', 3, , { || lOk := .T., lOk } )
	EndIf
Return
/** ------------------------------------------------------------------------- */
User Function CAOAPROA()
	Local nReg		:= 0

	DBSelectArea('Z16')
	Z16->(DBSetOrder(2))
	Z16->(DBGoTop())

	If Z16->( DBSeek(xFilial('Z16') + Z16->Z16_LC) )
		nReg := Z16->(Recno())

		FWExecView('Alteracao','EIC08P', 4, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */
User Function CAOAPROE()

	DBSelectArea('Z16')
	Z16->(DBSetOrder(2))
	Z16->(DBGoTop())

	If Z16->( DBSeek(xFilial('Z16') + Z16->Z16_LC) )
		FWExecView('Exclusao','EIC08P', 5, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOABLV()
	Local nReg		:= 0

	DBSelectArea('Z17')
	Z17->(DBSetOrder(2))
	Z17->(DBGoTop())

	If Z17->( DBSeek(xFilial('Z17') + Z17->Z17_LC) )
		nReg := Z17->(Recno())

		FWExecView('Visualizacao','EIC08B', 1, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOABLI()

	DBSelectArea('Z17')
	Z17->(DBSetOrder(2))
	Z17->(DBGoTop())

	If Z17->( DBSeek(xFilial('Z17') + Z17->Z17_LC) )
		MsgAlert('Já existe Carta de Crédito associada.')
	Else
		FWExecView('Inclusao','EIC08B', 3, , { || lOk := .T., lOk } )
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOABLA()
	Local nReg		:= 0

	DBSelectArea('Z17')
	Z17->(DBSetOrder(2))
	Z17->(DBGoTop())

	If Z17->( DBSeek(xFilial('Z17') + Z17->Z17_LC) )
		nReg := Z17->(Recno())

		FWExecView('Alteracao','EIC08B', 4, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return

/** ------------------------------------------------------------------------- */

User Function CAOABLE()

	DBSelectArea('Z17')
	Z17->(DBSetOrder(2))
	Z17->(DBGoTop())

	If Z17->( DBSeek(xFilial('Z17') + Z17->Z17_LC) )
		FWExecView('Exclusao','EIC08B', 5, , { || lOk := .T., lOk } )
	Else
		MsgAlert('Não existe Carta de Crédito associada.')
	EndIf
Return



