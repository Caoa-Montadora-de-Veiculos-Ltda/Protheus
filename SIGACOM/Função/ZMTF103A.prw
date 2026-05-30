#include "Protheus.ch"
#Include "TOTVS.Ch"

/*/{Protheus.doc} ZMTF103A
Função para classificar nota por container.
@author DAC - Denilso 
@since 28/06/2026
@version 1.0
@type function
/*/

Function U_ZMTF103A
Local _aArea        := GetArea()                                            As Array                   

Local _cAliasPesq   := GetNextAlias()      

	ZMTF103A01(_cAliasPesq)  //selecionar registros



Return Nil 


/*/{Protheus.doc} ZMTF103A01
//processa dados verificando notas em continee
@param  	 
@author 	DAC - Denilso
@version  	P12.1.25
@since  	28/06/2026
@return  	NIL
@obs        
@project	GAP607 - Gostaria de solicitar instrução ao metodo de apropriação por container, ou seja, a classificação das notas pelo número do container
@history
/*/
Static Function ZMTF103A01( )
Local _cPrazoIni 	:= DtoS(Date()+120)  					As Character	//limitar dt de emissao
Local _cWhere       := ""                                   As Character
Local _cQuery                                               As Character
Local _cMens                                                As Character
Local _cTable                                               As Character
Local _cAliasPesq                                           As Character    //:= GetNextAlias()      
          
Local _aSel													As Array
Local _aStru                                                As Array
Local _aBrwCab                                              As Array
Local _aCpoCab                                              As Array
Local _aSeek                                                As Array    
local _aTamSx3                                              As Array

Local _nPos                                                 As Numeric
Local nStatus                                               As Numeric
Local _oTable                                               As Object        
Local _oSay													As Object                                  
  
Begin Sequence
 	_oSay:SetText("Preparando base temporaria")
	ProcessMessage()

    _aCpoCab := {}
    Aadd( _aCpoCab, {"SD1", "D1_XCONHEC"	,.T.	}) 	
    Aadd( _aCpoCab, {"SA2", "A2_NOME" 		,.T.	}) 	
    Aadd( _aCpoCab, {"SD1", "D1_DOC"  		,.T.	}) 	
    Aadd( _aCpoCab, {"SD1", "D1_SERIE" 		,.T.	}) 	
    Aadd( _aCpoCab, {"SD1", "D1_EMISSAO" 	,.T.	}) 	
	aAdd( _aCpoCab, {/*alias*/,"SEL_OK" /*campo*/, "C" /*tipo*/, "OK" /*desc*/, 02 /*tamanho*/, 0 /*decimal*/, /*picture*/, "'"+Space(02)+"'" /*Default*/, .F. /*não ncluir no browse*/})

    _aBrwCab    := {}
    _aStru      := {}  //Estrutura do Banco
	_aSel		:= {}  //Campos selecinaveis
    For _nPos := 1 To Len(_aCpoCab)
        If Len(_aCpoCab[_nPos]) == 3
            _aTamSx3 := TamSX3(_aCpoCab[_nPos,2])
            If _aCpoCab[_nPos,Len(_aCpoCab[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwCab,{ RetTitle(_aCpoCab[_nPos,2]),;    //titulo
                                _aCpoCab[_nPos,2],;             //campo
                                _aTamSx3[03],;                  //tipo
                                _aTamSx3[01],;                  //tamanho
                                _aTamSx3[02],;                  //decimal
                             PesqPict(_aCpoCab[_nPos,1],_aCpoCab[_nPos,2]);  //pict
                          })
            Endif
            Aadd(_aStru, {_aCpoCab[_nPos,02], _aTamSx3[03], _aTamSx3[01], _aTamSx3[02] })
			AAdd(_aSel,  {_aCpoCab[_nPos,02]})
        Else  
            If _aCpoCab[_nPos,Len(_aCpoCab[_nPos])]  //Valida se a coluna irá para o Browse
                Aadd(_aBrwCab,{ _aCpoCab[_nPos,4],;             //titulo
                                _aCpoCab[_nPos,2],;             //campo
                                _aCpoCab[_nPos,3],;             //tipo
                                _aCpoCab[_nPos,5],;             //tamanho    
                                _aCpoCab[_nPos,6],;             //decimal
                                _aCpoCab[_nPos,7];              //pict
                                })
             Endif
            Aadd(_aStru, { _aCpoCab[_nPos,02], _aCpoCab[_nPos,03], _aCpoCab[_nPos,05], _aCpoCab[_nPos,06] })
			AAdd(_aSel,  {_aCpoCab[_nPos,08]})  //Conteudo
        Endif
    Next

    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"D1_XCONHEC", "D1_DOC"		, "D1_SERIE"} )
    _oTable:AddIndex("INDEX2", {"D1_DOC"	, "D1_SERIE"	, "D1_XCONHEC"} )
    _oTable:AddIndex("INDEX3", {"A2_NOME"   , "D1_XCONHEC"	} )
    //Definir campos para pesquisa
    _aSeek := {}
    aAdd(_aSeek,{"Container"  	,{{"","C",TamSx3("D1_XCONHEC")[1]	,0	,RetTitle("D1_XCONHEC")	,PesqPict( "SD1", "D1_XCONHEC")}} } )
    aAdd(_aSeek,{"Nota"			,{{"","C",TamSx3("D1_DOC")[1]		,0	,RetTitle("D1_DOC")		,PesqPict( "SD1", "D1_DOC")}} } )
    aAdd(_aSeek,{"Fornecedor"	,{{"","C",TamSx3("A2_NOME")[1]		,0	,RetTitle("A2_NOME")	,PesqPict( "SA2", "A2_NOME")}} } )

    _oTable:Create()
    _cAliasPesq := _oTable:GetAlias()
    _cTable     := _oTable:GetRealName()

	_cWhere     := ""

    _cQuery := " INSERT INTO "+_cTable+" "+ CRLF
    _cQuery += " ( "+ CRLF
    For _nPos := 01 To Len(_aStru)
        _cQuery += ", "
        _cQuery += _aStru[_nPos,1] + CRLF
    Next _nPos
    _cQuery += " ,D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery += " ) "+ CRLF

    _cQuery += "SELECT  "							                                    
    For _nPos := 01 To Len(_aSel)
        _cQuery += ", "
        _cQuery += _aSel[_nPos,1]	+ CRLF										
    NEXT _nPos
    _cQuery += "        , ' '               AS  D_E_L_E_T_ "				                        + CRLF       
    _cQuery += "        , ROW_NUMBER() OVER (ORDER BY D1_XCONHEC)  AS  R_E_C_N_O_ "					+ CRLF        
    _cQuery += " FROM "+RetSqlName("SD1")+" SD1 "                                                   + CRLF                    
    _cQuery += " JOIN "+RetSqlName("SF1")+" SF1 "                                                   + CRLF 
    _cQuery += "   	ON  SF1.D_E_L_E_T_ 	= '  '  "					                                + CRLF                  
    _cQuery += "    AND  SF1.F1_FILIAL  = SD1.D1_FILIAL " 	                                		+ CRLF               
    _cQuery += "    AND SF1.F1_DOC      = SD1.D1_DOC "   			                            	+ CRLF            
    _cQuery += "    AND SF1.F1_SERIE    = SD1.D1_SERIE "   			                            	+ CRLF            
    _cQuery += "    AND SF1.F1_FORNECE  = SD1.D1_FORNECE "   			                            + CRLF            
    _cQuery += "    AND SF1.F1_LOJA     = SD1.D1_LOJA "   			                            	+ CRLF            
    _cQuery += "    AND SF1.F1_STATUS   = ' ' "   			                            			+ CRLF            
    _cQuery += " JOIN "+RetSqlName("SA2")+" SA2 "                                                   + CRLF 
    _cQuery += "   	ON  SA2.D_E_L_E_T_ = '  '  "					                                + CRLF                  
    _cQuery += "    AND SA2.A2_FILIAL   = '"+FwXFilial("SA2")+"' " 	                                + CRLF               
    _cQuery += "    AND SA2.A2_COD   	= SF1.F1_FORNECE "   			                            + CRLF            
    _cQuery += "    AND AND SA2.A2_LOJA	= SF1.F1_LOJA "		     		                           	+ CRLF             
    _cQuery += " WHERE SD1.D_E_L_E_T_   = '  ' "						                            + CRLF                   
    _cQuery += "    AND SD1.D1_FILIAL   = '"+FwXFilial("SD1")+"' " 	                                + CRLF              
    _cQuery += "    AND SD1.D1_EMISSAO  >= '"+DtoS(_cPrazoIni)+"' " 	                         	+ CRLF              
    _cQuery += "    AND SD1.D1_XCONHEC 	IN "+FormatIn(_cContaineirs,";")+" "                  		+ CRLF        
    _cQuery += "    AND SD1.D1_XCONT 	<> ' ' "					                             	+ CRLF                   
    _cQuery += " ORDER BY SD1.D1_XCONHEC "                                               			+ CRLF

 	_oSay:SetText("Selecionando Registros")
	ProcessMessage()

	nStatus := TCSqlExec(_cQuery)
    If (nStatus < 0)
        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    
    Endif

    (_cAliasPesq)->(DbGoTop())
	If (_cAliasPesq)->(Eof())
		_cMens := "Nao existe dados para este processo"  
        FWAlertWarning(OemToAnsi(_cMens),"ATENÇÃO")      
        Break  
	Endif
    ZMTF103A02( _cAliasPesq, _aBrwCab, _aSeek )

End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
    _oTable:Delete()
	Ferase(_cTable+GetDBExtension())
Endif      
Return Nil


/*/{Protheus.doc} ZMTF103A02
Visualizar Containers com notas a classificar
@author     DAC - Denilso 
@since      29/05/2026
@version    1.0
@obs        
/*/
Static Function ZMTF103A02( _cAliasPesq, _aBrwCab, _aSeek)
Local _cTitulo      := ""                                       As Character    
Local _oMarkBrw                                                 As Object
Local  _oSay                                                    As Object
Local _lRet                                                     As Logical 
Local _aRotAnt    	:= aRotina 									As Array
Begin Sequence
    aRotina := {}
    DbSelectArea(_cAliasPesq)
    (_cAliasPesq)->(DbSetOrder(1))
	(_cAliasPesq)->(DbGotop())   

    _cTitulo := "Container - Classificar Notas Fiscais "+_cProcessoDe
    
	_oMarkBrw := FWMarkBrowse():New()
    _oMarkBrw:SetDescription(OemToAnsi( _cTitulo )) //Veículos | Bloqueio / Desbloqueio
	_oMarkBrw:SetAlias( _cAliasPesq )       //Indica o alias da tabela que será utilizada no Browse
	_oMarkBrw:SetTemporary(.T.)              //Indica que o Browse utiliza tabela temporária
    _oMarkBrw:SetFields(_aBrwCab)
    _oMarkBrw:SetFieldMark( 'SEL_OK' )      //Necessario criar este campo na tabela tamanho 2 caracter  não utilizado
    //https://www.google.com/search?q=advpl+fwmarkbrowse+desabilitar+sele%C3%A7%C3%A3o+multiplos+registros&rlz=1C1GCEJ_enBR1057BR1057&sca_esv=be849326a0031e5c&biw=1366&bih=607&ei=f4WMafqkJP3Z5OUPiZu96A4&ved=0ahUKEwi64JiAx9GSAxX9LLkGHYlND-0Q4dUDCBE&uact=5&oq=advpl+fwmarkbrowse+desabilitar+sele%C3%A7%C3%A3o+multiplos+registros&gs_lp=Egxnd3Mtd2l6LXNlcnAiPGFkdnBsIGZ3bWFya2Jyb3dzZSBkZXNhYmlsaXRhciBzZWxlw6fDo28gbXVsdGlwbG9zIHJlZ2lzdHJvczIIEAAYgAQYogQyBRAAGO8FMgUQABjvBTIIEAAYgAQYogQyCBAAGIAEGKIESNKEAlCUCVjQggJwAngBkAEAmAHGAaAB4SuqAQQwLjQxuAEDyAEA-AEBmAIroAKULcICChAAGLADGNYEGEfCAgYQABgWGB7CAgUQIRigAcICBBAhGBWYAwCIBgGQBgiSBwYyLjM5LjKgB_x1sgcGMC4zOS4yuAeJLcIHBzAuMzIuMTHIB2uACAA&sclient=gws-wiz-serp
    // 3. DESABILITAR SELEÇÃO MÚLTIPLA
    // Define que o browse só permite marcar um registro por vez
    //_oMarkBrw:SetSingleSelect(.T.) 
    //Cria botão sair caso não esteja previsto  
    //_oMarkBrw:ForceQuitButton()                  
	_oMarkBrw:SetMenuDef('')            //funcionalidade corrente  // Nome do fonte onde esta a função MenuDef
    _oMarkBrw:SetAmbiente(.T.)              //Habilita a utilização da funcionalidade Ambiente no Browse
    _oMarkBrw:SetFixedBrowse(.T.)
    _oMarkBrw:SetWalkThru(.F.)              //Habilita a utilização da funcionalidade Walk-Thru no Browse
	_oMarkBrw:SetFilterDefault( "" )        //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	_oMarkBrw:SetUseFilter(.T.)
	_oMarkBrw:SetDBFFilter(.T.)
    _oMarkBrw:DisableDetails()
	_oMarkBrw:DisableReport()
    _oMarkBrw:SetSeek(.T., _aSeek)          //Habilita a utilização da pesquisa de registros no Browse
	/*
    _oMarkBrw:AddLegend( "EMPTY(B1_POSIPI)  "                               , "WHITE"	  , OemToAnsi("Produto não cadastrado")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI <> W7_NCM .AND. B1_POSIPI <> W8_TEC"    , "RED"       , OemToAnsi("Divergente em DI e Invoice")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI <> W7_NCM .AND. B1_POSIPI == W8_TEC"    , "BLUE"      , OemToAnsi("Divergente em DI ")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI == W7_NCM .AND. B1_POSIPI <> W8_TEC"    , "YELLOW"    , OemToAnsi("Divergente em Invoice")  )  
	*/
	_oMarkBrw:bAllMark := { || FwMsgRun(,{ |_oSay| If(SetMarkAll( _oMarkBrw, _cAliasPesq, @_oSay ), _oMarkBrw:Refresh(.T.),_oMarkBrw:Refresh()) }, "Selecionando Registros", "Aguarde..."), _oMarkBrw:Refresh(.T.)  }

    _oMarkBrw:AddButton("Classificar Notas" , { ||;
	                                        FwMsgRun(,{ |_oSay| _lRet := ZMTF103A03( @_oMarkBrw, _cAliasPesq, @_oSay) }, "Aguarde Analisando Registros ", "Aguarde...") ,;
                                            If(_lRet, Self:End(), _oMarkBrw:Refresh() ) } ) 
    _oMarkBrw:AddButton( "Sair"         , {|| If(FWAlertYesNo( "Sair da Seleção ?", 'ATENCAO' ),Self:End(),_oMarkBrw:Refresh())} )

    _oMarkBrw:Activate()

End Sequence 
aRotina := _aRotAnt    
Return Nil


/*/{Protheus.doc} ZMTF103A04
Informar TES para classificação
@author     DAC - Denilso 
@since      29/05/2026
@version    1.0
@obs        
/*/
Static Function ZMTF103A03(@_oMarkBrw, _cAliasPesq, _oSay)
Local _lRet := .F. 
Local _cCadastro    := OemToAnsi("Classificar")                        		As Character
Local _cTitle  	    := OemToAnsi("Informr TES e Tipo de Frete")         	As Character
Local _cTES 			:= Space(TamSX3("D1_TES")[1]) 	                        
Local _cTPFre 		:= Space(TamSX3("F1_TPFRETE")[1]) 	                    

Local _aSays	    := {}                                                   As Array
Local _aButtons	    := {}                                                   As Array
Local _aPar    	    := {}                                                   As Array
Local _aRet    	    := {}                                                   As Array    
Local _aRotinaAnt   := {}                                                   As Array
Local _nRet			:= 0                                                    As Numeric

Begin Sequence 

    aAdd(_aPar,{1,OemToAnsi("Informar TES 			: ") ,_cTES			,/*"@!"*/	,".T."	,"SF4" 	,".T."	,100,.F.}) 
    aAdd(_aPar,{1,OemToAnsi("Informar Tipo de Frete : ") ,_cTPFre		,/*"@!"*/	,".T."	,  		,".T."	,100,.F.}) 

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem  como objetivo Classificar notas fiscais.")) 
	aAdd(_aSays,OemToAnsi("de acordo com Container selecionado, necessario informar TES")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZMTF103A04",.T.,.T.) 	}})

	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
	    Break
	Endif
	If Len(_aRet) == 0
    	Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
    	Break 
    Endif

	FwMsgRun(,{ |_oSay| ZMTF103A04( _aRet, _oMarkBrw, _cAliasPesq, @_oSay) }, "Aguarde Analisando Registros ", "Aguarde...")  

    aRotina := _aRotinaAnt
    RestArea(_aArea)

End Sequence

Return _lRet 




/*/{Protheus.doc} ZMTF103A04
Processar os registros selecionados no browse
@author     DAC - Denilso 
@since      29/05/2026
@version    1.0
@obs        
/*/
Static Function ZMTF103A04( _aRet, _oMarkBrw, _cAliasPesq, _oSay)
Local _lRet         := .T.                                              As Logical
Local _nPocessado 	:= 0                                                As Numeric
Local _nSelecionado	:= 0                                                As Numeric
Local _cTes 		:= _aRet[1]											As Character
Local _cTpFre 		:= _aRet[2]											As Character

Begin Sequence

    If (_cAliasPesq)->(Eof())
        _lRet := .F.
        Break
        FWAlertWarning("Não existe registros a serem selecionados.","ATENÇÃO")
    Endif

    If !FWAlertYesNo( "Processar registros Selecionados ?", 'ATENCAO' )
        _lRet := .F.
        Break
    Endif

	(_cAliasPesq)->(DbGotop())
	_oSay:SetText("Registros Lidos : "+StrZero(_nPocessado,6)+" Campos Atualizados : "+ StrZero(_nSelecionado,6))
	ProcessMessage()

	While (_cAliasPesq)->(!Eof())
        _nPocessado ++
	    If _oMarkBrw:IsMark()  .And. !Empty((_cAliasPesq)->B1_POSIPI) 
            If PesqCont((_cAliasPesq)->D1_XCONHEC)  
			    _nSelecionado ++
                //classificar nota por container
                //Atualizar SD1
            Endif     
        Endif
		_oSay:SetText("Registros Lidos : "+StrZero(_nPocessado,6)+" Campos Atualizados : "+ StrZero(_nSelecionado,6))
		ProcessMessage()
        (_cAliasPesq)->(DbSkip())
     EndDo
End Sequence 
Return _lRet 


//Marcar Todos
Static Function  SetMarkAll( _oMarkBrw, _cAliasPesq, _oSay  )
Local _nPocessado 	:= 0                                        As Numeric      
Local _nSelecionado	:= 0                                        As Numeric
Local _cMark        := ""                                       As Character
Local _lRet         := .T.                                      As Logical

Begin Sequence 

    If (_cAliasPesq)->(Eof())
        _lRet := .F.
        Break
        FWAlertWarning("Não existe registros a serem selecionados.","ATENÇÃO")
    Endif
    _cMark := If(!_oMarkBrw:IsMark(), _oMarkBrw:Mark(),"")
    If !FWAlertYesNo( "Deseja "+If(Empty(_cMark),"desmarcar","marcar") +" todos os registros com ?", 'ATENCAO' )
        _lRet := .F.
        Break 
    Endif 
	_oSay:SetText("Registros Lidos : "+StrZero(_nPocessado,6)+" Registros Atualizados : "+ StrZero(_nSelecionado,6))
	ProcessMessage()

	(_cAliasPesq)->(DbGotop())
	While (_cAliasPesq)->(!Eof())
		_nPocessado ++	
		If (_cAliasPesq)->SEL_OK <> _cMark  .And. RecLock( _cAliasPesq, .F. )
			_nSelecionado ++
			(_cAliasPesq)->SEL_OK	:= _cMark
			(_cAliasPesq)->(MsUnlock())
		Endif
		_oSay:SetText("Registros Lidos : "+StrZero(_nPocessado,6)+" Registros Atualizados : "+ StrZero(_nSelecionado,6))
		ProcessMessage()
		(_cAliasPesq)->(DbSkip())
	Enddo
End Sequence

Return _lRet









/*
//Selecionar registros que estão pr classificar
Static Function ZMTF103A0(_cAliasPesq)
Local _cAliasPesq   := GetNextAlias()      
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
        SELECT D1_XCONHEC 	 
		FROM %Table:SD1% SD1 
        JOIN %Table:SF1% SF1 
    		ON  SF1.%notDel%  
    		AND SF1.F1_FILIAL   = SD1.D1_FILIAL
    		AND SF1.F1_DOC      = SD1.D1_DOC
    		AND SF1.F1_SERIE    = SD1.D1_SERIE
    		AND SF1.F1_FORNECE  = SD1.D1_FORNECE
    		AND SF1.F1_LOJA     = SD1.D1_LOJA
    		AND SF1.F1_STATUS   = ' '
        JOIN %Table:SA2% SA2 
    		ON  SA2.%notDel%  
    		AND SA2.A2_FILIAL   = %xFilial:SA2%
			AND SA2.A2_COD   	= SF1.F1_FORNECE
			AND SA2.A2_LOJA		= SF1.F1_LOJA
		WHERE SD1.%notDel%
    		AND SD1.D1_FILIAL 	=  %xFilial:SD1%
    		AND SD1.D1_EMISSAO  >= %Exp:_cPrazoIni%
			AND SD1.D1_XCONHEC 	IN %Exp:FormatIn(_cContaineirs,";")
    		AND SD1.D1_XCONT 	<> ' '
		GROUP BY SD1.D1_XCONHEC
		ORDER BY 1    
	EndSql

	If (_cAliasPesq)->(Eof())  
*/

