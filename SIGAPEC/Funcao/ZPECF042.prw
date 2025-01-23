#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#include "totvs.ch"

/*/{Protheus.doc} ZPECF042
Sugestão de Compras
@type  Function
@author Victor Gisoldi Matos
@since 13/12/2024
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
User Function ZPECF042()

Local oBrowse := Nil
Local aArea := GetArea()

Local nPos
Local cTitulo := "Sugestao de Compras"
Local oColumn

Static aPrev 	:= {}
Static _aRet	:= {}
Static cAlias 	:= GetNextAlias()
Static _cFil 	:= FwXFilial("SB1") 

Begin Sequence

	If !ProcSuge( )

		Break

	Else

		DbSelectArea(cAlias)

		oBrowse := FWMBrowse():New()
		oBrowse:SetAlias(cAlias)
		oBrowse:SetDescription(cTitulo)
		For nPos := 1 To Len(aPrev)
			_xValor := aPrev[nPos,2]
			oColumn := FWBrwColumn():New()
			//oColumn:SetData({||_aFil[Self:_OBrPlan:nAt,_aColuna[nPos,2]]})
			oColumn:SetData(&("{ ||" + _xValor + " }"))
			oColumn:SetTitle(aPrev[nPos,1])
			oColumn:SetSize(aPrev[nPos,4])
			oColumn:SetDecimal(aPrev[nPos,5])
			oColumn:SetPicture(aPrev[nPos,6])
			oColumn:SetEdit(.T.)
			oBrowse:SetColumns({oColumn})
		Next

		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    

		oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Processando Sugestão de Compras", "Aguarde...")  },,,, .F., 2 )  

		oBrowse:Refresh(.T.) // Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		oBrowse:Activate() 
		

	EndIf

End Sequence

If ValType(cAlias) == "C" .And. Select((cAlias)) <> 0
	(cAlias)->(DbCloseArea())
Endif    

RestArea(aArea)

Return

/*/{Protheus.doc} ProcSuge
    (long_description)
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 18/12/2024
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function ProcSuge( _oSay )

Local _aSays	    := {}
Local _aButtons	    := {}
Local _cCadastro    := OemToAnsi("Sugestão de Compras")
Local _cTitle  	    := OemToAnsi("Sugestão de Compras")   
Local _aPar    	    := {}

Local _nRet			:= 0
Local _cCodProdDe	:= Space(TamSx3("B1_COD")[1]) 
Local _cCodProdAte	:= Space(TamSx3("B1_COD")[1]) 
Local _cMarca	    := Space(TamSx3("BM_CODMAR")[1])
Local _cGrupo		:= Space(TamSx3("BM_GRUPO")[1])
Local _dMeses 		:= ctod(Space(8))
Local _cMeses		:= ""
//Local _dDataCurva   := Date()
//Local _nMesExcesso  := 0

Local _cChave		:= ""
Local _lRet			:= .T.
Local _nPos

Begin Sequence

	//Garantir que o processamento seja unico
	_cChave		:= AllTrim(FWCodEmp())+"ZPECF042"
	If !LockByName(_cChave,.T.,.T.)  
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.
		For _nPos := 1 To 10
			Sleep( 3000 ) // Para o processamento por 3 segundos
			If LockByName("_cChave",.T.,.T.)
				_lRet := .T.
			EndIf
		Next		
		If !_lRet
			MSGINFO("Já existe um processamento em execução rotina ZPECF042, aguarde!", "[ZPECF042] - Atenção" )
			Break
		EndIf
	EndIf

	//	DbSelectArea("SZO")
	aAdd(_aPar,{1,OemToAnsi("Produto de")	,_cCodProdDe	,"@!"	,".T."	,"SB1"	,".T."	,100	,.F.	}) 
	aAdd(_aPar,{1,OemToAnsi("Produto ate")	,_cCodProdAte	,"@!"	,".T."	,"SB1"	,".T."	,100	,.F.	}) 
	aAdd(_aPar,{1,OemToAnsi("Marca")		,_cMarca		,"@!"	,".T."	,"VE1"	,".T."	,100	,.F.	}) 
	aAdd(_aPar,{1,OemToAnsi("Grupo")		,_cGrupo		,"@!"	,".T."	,"SBM"	,".T."	,100	,.F.	})
	aAdd(_aPar,{1,OemToAnsi("Até o mês")	,_dMeses		,"@D"	,".T."	,	    ,".T."	,100	,.T.	})
	//	aAdd(_aPar,{1,OemToAnsi("Data Curva     : ") ,_dDataCurva		    ,"@D"		,".T."	,	    ,".T."	,100,.T.}) 
	//	aAdd(_aPar,{1,OemToAnsi("Meses Excesso  : ") ,_nMesExcesso		    ,"@E 99,999",".T."	,	    ,".T."	,100,.F.}) 

	//aAdd(_aPar,{3,OemToAnsi("Atualiza Base: ") ,2 ,{"SIM","NAO"}	,80,"",.F.})  

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem como objetivo o Processamento da Sugestão de Compras,")) 
	aAdd(_aSays,OemToAnsi("conforme definição dos Parametros.")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1										}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()												}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZPECF042",.T.,.T.)	}})

	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
		_lRet := .F.
		Break
	Endif
	If Len(_aRet) == 0
		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1) 
		_lRet := .F.  
		Break 
	Endif

	_cCodProdDe		:= _aRet[1]
	_cCodProdAte	:= _aRet[2]
	_cMarca			:= _aRet[3]
	_cGrupo			:= _aRet[4]
	_cMeses			:= DtoS(_aRet[5])

	SB1->(DbSetOrder(1))
	If !Empty(_cCodProdDe) .And. !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdDe))
		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Produto "+AllTrim(_cCodProdDe)+" não cadastrado"),4,1) 
		_lRet := .F.  
		Break 
	Endif
	If !Empty(_cCodProdAte) .And. AllTrim(_cCodProdAte) <> Replicate("Z",Len(AllTrim(_cCodProdAte))) 
		If !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdAte))
			Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Produto "+AllTrim(_cCodProdAte)+" não cadastrado"),4,1) 
			_lRet := .F.  
			Break 
		Endif
	Endif
	VE1->(DbSetOrder(1))
	If !Empty(_cMarca) .And. !VE1->(DbSeek(FwXFilial("VE1")+_cMarca))
		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Marca "+AllTrim(_cMarca)+" não cadastrada"),4,1)
		_lRet := .F.   
		Break 
	Endif 

	FwMsgRun(,{ |_oSay| BusDad(_cFil,_aRet, @_oSay ) }, "Processando a Sugestão de Compras", "Aguarde...")  
	//Libera para utilização de outros usuarios
	//oBrowse:Refresh(.T.)
End Sequence
//Desbloquear processamento
If !Empty(_cChave)
	UnLockByName(_cChave,.T.,.T.)
Endif

Return _lRet

/*/{Protheus.doc} BusDad
	Busca dados do Processamento
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 13/12/2024
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BusDad( _cFil , _aRet , _oSay )

Local nPos			:= 0
Local aStru			:= {}
Local oTable
Local cQuery		:= ""
Local aCampos		:= {}
Local cTable		:= ""
Local _cCodProdDe	:= ""
Local _cCodProdAte	:= ""
Local _cMarca		:= ""
Local _cGrupo		:= ""
Local _dMeses		:= ""

Default _aRet := {"","","",""}

Begin Sequence

	_cCodProdDe		:= _aRet[1]
	_cCodProdAte	:= _aRet[2]
	_cMarca			:= _aRet[3]
	_cGrupo			:= _aRet[4]
	_dMeses			:= zExe112(_aRet[5])

	If Select((cAlias)) <> 0
		(cAlias)->(DbCloseArea())
		//Ferase(_cTable+GetDBExtension())
   		//oTable:Delete()
	Endif     

    aCampos := {}
    Aadd( aCampos, {"SB1", "B1_COD"  	,.T.})	// Cod Produto
    Aadd( aCampos, {"SB1", "B1_DESC"  	,.T.})	// Descri Produto
    Aadd( aCampos, {"SB1", "B1_TIPO"  	,.T.})	// Tipo Produto
	Aadd( aCampos, {"SZO", "ZO_MARCA"	,.T.})	// Marca
	Aadd( aCampos, {"SZO", "ZO_CURVQTD"	,.T.})	// Curva
    //Aadd( aCampos, {"SB1", "B1_LOCPAD"	,.T.})	// Local Padrao
    //Aadd( aCampos, {"SB2", "B2_LOCAL"	,.T.})	// Local
    Aadd( aCampos, {"SB1", "B1_UM"   	,.T.})	// Unidade de Medida
    Aadd( aCampos, {"SB1", "B1_EMIN"	,.T.})	// Estoque Minimo
    Aadd( aCampos, {"SB1", "B1_ESTSEG"	,.T.})	// Estoque de Seguranca
    Aadd( aCampos, {"SB2", "B2_QATU"  	,.T.})	// Saldo Atual
	aAdd( aCampos, {"SB1", "RECNO"     	, "N","Recno"    , 10, 0, "@!",.F. /*não ncluir no browse*/})

	aPrev	:= {}
    aStru	:= {}  // Estrutura do Banco
    For nPos := 1 To Len(aCampos)
		If Len(aCampos[nPos]) == 3
			aTamSx3 := TamSX3(aCampos[nPos,2])
			If aCampos[nPos,Len(aCampos[nPos])]				//Valida se a coluna irá para o Browse
                Aadd(aPrev,{ RetTitle(aCampos[nPos,2]),;    //titulo
                                aCampos[nPos,2],;			//campo
                                aTamSx3[03],;				//tipo
                                aTamSx3[01],;				//tamanho
                                aTamSx3[02],;				//decimal
                                PesqPict(aCampos[nPos,1],aCampos[nPos,2]),;	//pict
                                AllTrim(SX3->(X3Cbox())) ;                  //Combo
                        	})
            Endif
			Aadd(aStru, {aCampos[nPos,02], aTamSx3[03], aTamSx3[01], aTamSx3[02] })
		Else
		    If aCampos[nPos,Len(aCampos[nPos])]		//Valida se a coluna irá para o Browse
                Aadd(aPrev,{ aCampos[nPos,4],;		//titulo
                                aCampos[nPos,2],;	//campo
                                aCampos[nPos,3],;	//tipo
                                aCampos[nPos,5],;	//tamanho    
                                aCampos[nPos,6],;	//decimal
                                aCampos[nPos,7],;	//pict
                                "";					//Combo
                                })
            Endif
            Aadd(aStru, { aCampos[nPos,02], aCampos[nPos,03], aCampos[nPos,05], aCampos[nPos,06] })

		EndIf
    Next

	// Calculo dos dias uteis


    oTable := FWTemporaryTable():New()
    oTable:SetFields(aStru)
    oTable:Create()
    cAlias := oTable:GetAlias()

    cTable := oTable:GetRealName()

    cQuery := " INSERT INTO "+cTable+"                                                                                    "+(Chr(13)+Chr(10))
    cQuery += " ("
    For nPos := 01 To Len(aStru)
        cQuery += aStru[nPos,1]
        cQuery += ", "
    NEXT nPos
    cQuery += " D_E_L_E_T_, R_E_C_N_O_ "  
    cQuery += " )"															+ CRLF

    //Carrega campos
	cQuery +=	" SELECT DISTINCT "											+ CRLF
	For nPos := 01 To Len(aStru)
		If aStru[nPos,1] == "RECNO"
     	   cQuery += "      " + If(nPos > 1,","," ") + " SB1.R_E_C_N_O_"	+ CRLF                    
		Else 
			If aStru[nPos,1] == "B2_QATU"
				cQuery += "      ,SUM(" + aStru[nPos,1] + ") "				+ CRLF  
			Else
        		cQuery += "      " + If(nPos > 1,","," ") + aStru[nPos,1]	+ CRLF  
			EndIf    
		Endif
    Next
	cQuery += "		,' '                 AS  D_E_L_E_T_ "					+ CRLF       
    cQuery += "		, SB1.R_E_C_N_O_     AS  R_E_C_N_O_ "					+ CRLF
	cQuery +=	" FROM "+RetSqlName('SB1')+" SB1 " 							+ CRLF
	cQuery +=	"	JOIN "+RetSqlName('SB2')+" SB2 " 						+ CRLF
	cQuery += 	"		ON SB2.B2_FILIAL = '"+FwXFilial("SB2")+"' "			+ CRLF
	cQuery +=	" 		AND SB2.B2_COD = SB1.B1_COD " 						+ CRLF
	cQuery +=	" 		AND SB2.D_E_L_E_T_ = ' ' " 							+ CRLF
	cQuery +=	"	JOIN "+RetSqlName('SZO')+" SZO " 						+ CRLF
	cQuery +=	"		ON SZO.ZO_FILIAL = '"+FwXFilial("SZO")+"' "			+ CRLF
	cQuery +=	"		AND SZO.ZO_COD = SB1.B1_COD "						+ CRLF
	cQuery +=	"		AND SZO.D_E_L_E_T_ = ' ' "							+ CRLF
	If !Empty( _cMarca )
		cQuery += "			AND SZO.ZO_MARCA = '"+ _cMarca +"' "			+ CRLF
	EndIf

	If !Empty( _cGrupo )
		cQuery += " "														+ CRLF
	EndIf

	cQuery +=	" WHERE SB1.D_E_L_E_T_ = ' ' " 								+ CRLF
	cQuery +=   " AND SB1.B1_FILIAL  = '"+ _cFil +"' "						+ CRLF
	/*
	If !Empty( _cCodProdDe ) .OR. !Empty( _cCodProdAte )
		cQuery += 	" AND SB1.B1_COD BETWEEN '" + _cCodProdDe + "' AND '" + _cCodProdAte + "' " + CRLF
	EndIf
	*/
	cQuery +=	" GROUP BY "												+ CRLF
	For nPos := 01 To Len(aStru)
		If aStru[nPos,1] == "RECNO"
     	   cQuery += "      " + If(nPos > 1,","," ") + " SB1.R_E_C_N_O_ "	+ CRLF                    
		ElseIf aStru[nPos,1] <> "B2_QATU"
        	cQuery += "      " + If(nPos > 1,","," ") + aStru[nPos,1]		+ CRLF   
		Endif
    Next
	cQuery += " ,' ', SB1.R_E_C_N_O_ "										+ CRLF
	cQuery +=	" ORDER BY SB1.B1_COD "										+ CRLF

	nStatus := TCSqlExec(cQuery)

    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    
    Endif

	(cAlias)->(DbGoTop())
	
	If (cAlias)->(Eof())
		MSGINFO( "Não existem dados para visualizar", "Atencao" )
		Break
	Endif

End Sequence

Return

/*{Protheus.doc} User Function zExe112
Retorna a quantidade de dias úteis entre duas datas
@type Function
@author Atilio
@since 13/12/2022
@obs 
    Função DateWorkDay
    Parâmetros
        + Data inicial
        + Data final
        + Se irá considerar sábados (.T.) ou não (.F.)
        + Se irá considerar domingos (.T.) ou não (.F.)
        + Se irá considerar feriados (.T.) ou não (.F.) - conforme a tabela 63 da SX5
    Retorno
        + Retorna a quantidade de dias úteis
*/ 

Static Function zExe112(dDataIni)
    Local aArea      := FWGetArea()
    //Local dDataIni   := Date()
    Local dDataFim   := Date() //sToD("20221213")
    Local nDiasUteis := 0
 
    //Busca quantos dias úteis há no intervalo
    nDiasUteis       := DateWorkDay(dDataIni, dDataFim)
 
    //Exibe a diferença
    //FWAlertInfo("Existe(m) " + cValToChar(nDiasUteis) + " dia(s) útil(eis)", "Teste DateWorkDay")
 
    FWRestArea(aArea)
Return nDiasUteis
