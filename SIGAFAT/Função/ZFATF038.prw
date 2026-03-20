#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF038
    Monitor de Notas Fiscais - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF038()

Local cTitulo	:= "Monitor de Notas Fiscais - Floor Plan" 							// Titulo do monitor
Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS

Begin Sequence

	If !(FwxFilial("ZB2") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	DbSelectarea("ZB1")
	ZB1->(DbSetOrder(1))
    oBrowse := FWMBrowse():New()

	// Configuracoes do browse principal
	oBrowse:SetAlias("ZB1")
	oBrowse:SetDescription(cTitulo)

	// Configuracoes adicionais do browse
	oBrowse:DisableDetails()
	oBrowse:SetAmbiente(.F.)
	oBrowse:SetWalkThru(.F.)
	oBrowse:ForceQuitButton()    

	// Botao para processar o calculo da Sugestao de compras
	//oBrowse:AddButton("Nf-e Sefaz"  	, { || FwMsgRun(,{ | _oSay | SPEDNFE() } , " ", "Aguarde..."	)  },,,, .F., 2 )

	oBrowse:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	oBrowse:Activate() 		// Exibe o browse

End Sequence

Return 

/*/{Protheus.doc} nomeStaticFunction
	(long_description)
	@type  Static Function
	@author user
	@since 16/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function nomeStaticFunction(param_name)

Local _aStruct 		:= {}
Local _nPos			:= 0

ZB2->(DbSetOrder(1))
ZB2->(DbGoTop())

//Campos constantes na Query
Aadd( _aStruct , "ZB2_FILIAL" ) 
Aadd( _aStruct , "ZB2_MONTAD" )
Aadd( _aStruct , "ZB2_ARQUIV" )
Aadd( _aStruct , "ZB2_LOTE"	  )  
Aadd( _aStruct , "ZB2_FONTE"  ) 
Aadd( _aStruct , "ZB2_DATA"   ) 
Aadd( _aStruct , "ZB2_HORA"   ) 
Aadd( _aStruct , "ZB2_STATUS" ) 
Aadd( _aStruct , "ZB2_OBS"    ) 
Aadd( _aStruct , "ZB2_TIPO"   )
//Aadd(_aStruct, "") 

_aStru := {}
For _nPos := 1 To Len(_aStruct)
    _aTamSx3 := TamSX3(_aStruct[_nPos])
    Aadd(_aStru, {_aStruct[_nPos], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })
Next

//_cTable := GetNextAlias()
_oTable := FWTemporaryTable():New()
_oTable:SetFields(_aStru)
_oTable:AddIndex("INDEX1", {"ZB2_MONTAD"} )
_oTable:Create()
_cAliasPesq := _oTable:GetAlias()

_cTable := _oTable:GetRealName()

_cQuery := " INSERT INTO " + _cTable + CRLF
_cQuery += " ( "
For _nPos := 01 To Len(_aStruct)
    _cQuery += _aStruct[_nPos]
    _cQuery += ", "
Next _nPos

_cQuery += " D_E_L_E_T_, R_E_C_N_O_ "   //campos que Nao aparecem no browse e devem ser preenchidos
_cQuery += " ) "+ CRLF

_cQuery += " WITH "+ CRLF
_cQuery += " 	MES_PONTOS AS( "+ CRLF   
_cQuery += "    		 SELECT SD2.D2_COD "+ CRLF
_cQuery += "     		, CASE "+ CRLF
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE('" + DtOs(_dDataCurva) + "', 'YYYYMMDD'), TO_DATE(D2_EMISSAO, 'YYYYMMDD')))+1 <=  " + AllTrim(Str(_nMesRef)) + " AND SUM(NVL(SD2.D2_QUANT,0)) > 0 " + CRLF	
_cQuery += "     			THEN NVL(SUM(SD2.D2_QUANT),0) " + CRLF    
_cQuery += "     			ELSE 0 " + CRLF
_cQuery += " 			  END AS TOT_QTDECURVA "+ CRLF
_cQuery += " 			, MAX(TRUNC(MONTHS_BETWEEN(TO_DATE('" + DtOs(_dDataCurva) + "', 'YYYYMMDD'), TO_DATE(D2_EMISSAO, 'YYYYMMDD')))+1) AS MESES " + CRLF
_cQuery += "     		, CASE "+ CRLF
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  01 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 18 " + CRLF  	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  02 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 17 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  03 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 16 " + CRLF  	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  04 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 15 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  05 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 14 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  06 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 13 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  07 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 12 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  08 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 11 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  09 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 10 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  10 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 09 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  11 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 08 " + CRLF   	
_cQuery += "     			WHEN TRUNC(MONTHS_BETWEEN(TO_DATE( '" + DtOs(_dDataCurva) + "' , 'YYYYMMDD' ) , TO_DATE(D2_EMISSAO , 'YYYYMMDD' ))) + 1 =  12 AND SUM(NVL(SD2.D2_QUANT,0)) > 0 THEN 07 " + CRLF   	
_cQuery += "    			ELSE 0 "+ CRLF
_cQuery += "     		END PONTOS "+ CRLF

_nStatus := TCSqlExec(_cQuery)

If (_nStatus < 0)

    MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
	_lRet := .F.
    Break    

Endif

_cTimeCalc := Time()
	
_oSay:SetText("Aguarde atualizando registros ... Hora: " + Time() )
ProcessMessage()
	
DbSelectArea(_cAliasPesq)
(_cAliasPesq)->(DbGotop())
Count To _nRegProcess	
(_cAliasPesq)->(DbGotop())
	
If (_cAliasPesq)->(Eof())

	_cMens := "Nao foi Calculado Curva para nenhum item !"  
	MSGINFO(_cMens , "Atencao" )
	Break

Endif

_nCount := 0

While (_cAliasPesq)->(!Eof())

	_nCount ++
	_oSay:SetText("Aguarde atualizando registros "+STRZero(_nCount,7)+" de "+STRZero(_nRegProcess,7)+" ... Hora: "+Time() )
	ProcessMessage()

	_lExclusive := !SZO->(DbSeek(FWxFilial("SZO")+(_cAliasPesq)->ZO_COD))

	If ! RecLock("SZO",_lExclusive)

		_cMens := "Nao foi possivel INCLUIR item !"  
		MSGINFO(_cMens , "Atencao" )
		Break

	Endif

	For _nPos := 1 To Len(_aStruct)

		_xValor	:= (_cAliasPesq)->(FieldGet(FieldPos(_aStruct[_nPos])))
		SZO->(FieldPut(FieldPos(_aStruct[_nPos]), _xValor))
		
		If AllTrim(_aStruct[_nPos]) $ "ZO_MESPVEN|ZO_MESUVEN|ZO_MESPCMP|ZO_MESUCMP"

			If ZPECF040AV( _aStruct[_nPos], @_xValor, _dDataCurva)  //regravo caso exista alteraÃ§Ãµes de dados

				SZO->(FieldPut(FieldPos(_aStruct[_nPos]), _xValor))

			Endif

		Endif

	Next

	SZO->(MSUnlock())
	//_ObrW:Refresh()
	(_cAliasPesq)->(DbSkip())

EndDo	

_ObrW:Refresh()

If Select((_cAliasPesq)) <> 0

	(_cAliasPesq)->(DbCloseArea())
	//Ferase(_cTable+GetDBExtension())
	_oTable:Delete()

Endif      

DbSelectArea("SZO")

Return
