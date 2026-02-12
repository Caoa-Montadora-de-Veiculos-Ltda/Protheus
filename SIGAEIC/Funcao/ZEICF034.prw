#Include "PROTHEUS.CH"
#INCLUDE "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"
#Include "fw-tlpp-object.th"
#Include "FWMBROWSE.CH"

/*/{Protheus.doc} ZEICF034
Integração  Fução p/ verificar se o NCM da importação bate c/ do cadatro de produto
@author 	A.Carlos
@since 		04/08/2025
@version 	undefined
@param		
@type 		User Function
@client   	CAOA _NUM
@return   	
@project 	GAP395 - Criação de uma rotina que, no momento que o usuário fizer uma pesquisa no SIGAEIC, o sistema irá verificar se o NCM do item da importação bate com o NCM do cadastro de produto, caso haja divergência, o sistema irá mostrar uma tela com os itens divergentes.
            DAC - Denilso - 08/02/2026 - Revitalizado  processo anteriormente estava gerando relatório agora irá mostrar os registros divergentes em um browse e dando a opção de atualizar o NCM do cadastro de produto ou não.
EIC	- Modulo
F 	- Função
034 - Sequencial
/*/
User Function ZEICF034()
Local _aArea        := GetArea()                                            As Array                   
Local _cCadastro    := OemToAnsi("Divergencias NCM")                        As Character
Local _cTitle  	    := OemToAnsi("Atualizar Divergencias NCM")              As Character
Local _cProcessoDe := Space(TamSX3("W7_PO_NUM")[1])                         As Character

Local _aSays	    := {}                                                   As Array
Local _aButtons	    := {}                                                   As Array
Local _aPar    	    := {}                                                   As Array
Local _aRet    	    := {}                                                   As Array    
Local _aRotinaAnt   := {}                                                   As Array
Local _nRet			:= 0                                                    As Numeric
Local _oSay			                                                        As Object


Begin Sequence 
    aAdd(_aPar,{1,OemToAnsi("Informar Processo : ") ,_cProcessoDe			,/*"@!"*/	,".T."	,"SW6PO" 	,".T."	,100,.F.}) 
	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem  como objetivo verificar divergencias referente NCM.")) 
	aAdd(_aSays,OemToAnsi("Informar processo para verificar NCM.")) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}})
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}})
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aPar,_cTitle,@_aRet,,,.T.,,,,"ZEICF034",.T.,.T.) 	}})

	FormBatch( _cCadastro, _aSays, _aButtons )
	If _nRet <> 1
	    Break
	Endif
	If Len(_aRet) == 0
    	Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1)   
    	Break 
    Endif

	FwMsgRun(,{ |_oSay| ZEICF034PR(_aRet, @_oSay ) }, "Aguarde Analisando Registros ", "Aguarde...")  

    aRotina := _aRotinaAnt
    RestArea(_aArea)

End Sequence
Return Nil


/*/{Protheus.doc} ZEICF034PR
//processa dados e gera log
@param  	 
@author 	A. Oliveira
@version  	P12.1.25
@since  	05/08/2025
@return  	NIL
@obs        Grava log das inconsistencias encontradas
@project
@history
/*/
Static Function ZEICF034PR(_aRet, _oSay )
Local _cProcessoDe  := _aRet[1]                             As Character
Local _cWhere       := ""                                   As Character
Local _cQuery                                               As Character
Local _cMens                                                As Character
Local _cTable                                               As Character
Local _cAliasPesq                                           As Character    //:= GetNextAlias()      
          

Local _aStru                                                As Array
Local _aBrwCab                                              As Array
Local _aCpoCab                                              As Array
Local _aSeek                                                As Array    
local _aTamSx3                                              As Array

Local _nPos                                                 As Numeric
Local nStatus                                               As Numeric
Local _oTable                                               As Object                                          
  
Begin Sequence
 	_oSay:SetText("Preparando base temporaria")
	ProcessMessage()

    _aCpoCab := {}
    Aadd( _aCpoCab, {"SB1", "B1_COD"  	,.T.}) 	
    Aadd( _aCpoCab, {"SB1", "B1_DESC"  	,.T.}) 	
    Aadd( _aCpoCab, {"SB1", "B1_POSIPI" , TamSX3("B1_POSIPI")[03]   ,"NCM Produto" , TamSX3("B1_POSIPI")[01]    , TamSX3("B1_POSIPI")[02]   , PesqPict("SB1","B1_POSIPI")      ,.T.})	
    Aadd( _aCpoCab, {"SW7", "W7_NCM" 	, TamSX3("W7_NCM")[03]      ,"NCM Itens DI" , TamSX3("W7_NCM")[01]      , TamSX3("W7_NCM")[02]      , PesqPict("SW7","W7_NCM")      ,.T.})	
    Aadd( _aCpoCab, {"SW8", "W8_TEC" 	, TamSX3("W8_TEC")[03]      ,"NCM Invoice"  , TamSX3("W8_TEC")[01]      , TamSX3("W8_TEC")[02]      , PesqPict("SW8","W8_TEC")      ,.T.})	
    Aadd( _aCpoCab, {"SW7", "W7_HAWB"  	,.T.}) 	
    Aadd( _aCpoCab, {"SW7", "W7_EX_NCM" , TamSX3("W7_EX_NCM")[03]   ,"EX NCM DI"    , TamSX3("W7_EX_NCM")[01]   , TamSX3("W7_EX_NCM")[02]   , PesqPict("SW7","W7_EX_NCM")   ,.F.})	
    Aadd( _aCpoCab, {"SW8", "W8_EX_NCM" , TamSX3("W8_EX_NCM")[03]   ,"EX NCM Invoi" , TamSX3("W8_EX_NCM")[01]   , TamSX3("W8_EX_NCM")[02]   , PesqPict("SW8","W8_EX_NCM")   ,.F.})	
    Aadd( _aCpoCab, {"SW7", "W7_PO_NUM" ,.T.}) 	

 	aAdd( _aCpoCab, {"SB1","NRECSB1"     , "N","Recno Produto"      , 10, 0,    ,.F. /*não ncluir no browse*/})
	aAdd( _aCpoCab, {"SW7","NRECSW7"     , "N","Recno DI"           , 10, 0,    ,.F. /*não ncluir no browse*/})
	aAdd( _aCpoCab, {"SW8","NRECSW8"     , "N","Recno Invoice"      , 10, 0,    ,.F. /*não ncluir no browse*/})
	aAdd( _aCpoCab, {     ,"SEL_OK"      , "C","OK"                 , 02, 0,    ,.F. /*não ncluir no browse*/})

    _aBrwCab    := {}
    _aStru      := {}  //Estrutura do Banco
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
        Endif
    Next

 
    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(_aStru)
    _oTable:AddIndex("INDEX1", {"B1_COD"    , "W7_PO_NUM"} )
    _oTable:AddIndex("INDEX2", {"W7_HAWB"   , "W7_PO_NUM"} )
    //Definir campos para pesquisa
    _aSeek := {}
    aAdd(_aSeek,{"Cod Produto"  ,{{"","C",TamSx3("B1_COD")[1],0,RetTitle("B1_COD"),PesqPict( "SB1", "B1_COD")}} } )
    aAdd(_aSeek,{"Processo"	    ,{{"","C",TamSx3("W7_HAWB")[1],0,RetTitle("W7_HAWB"),PesqPict( "SW7", "W7_HAWB")}} } )

    _oTable:Create()
    _cAliasPesq := _oTable:GetAlias()
    _cTable     := _oTable:GetRealName()

	_cWhere     := ""

    _cQuery := " INSERT INTO "+_cTable+"                                                                                    "+(Chr(13)+Chr(10))
    _cQuery += " ("
    For _nPos := 01 To Len(_aStru)
        _cQuery += _aStru[_nPos,1]
        _cQuery += ", "
    NEXT _nPos
    _cQuery += " D_E_L_E_T_, R_E_C_N_O_ "  
    _cQuery += " )"+ CRLF

    _cQuery += " SELECT   COALESCE(SB1.B1_COD   , ' ') "							                + CRLF                    
    _cQuery += "        , COALESCE(SB1.B1_DESC  , ' ') "								            + CRLF                      
    _cQuery += "        , COALESCE(SB1.B1_POSIPI, ' ') "								            + CRLF                      
    _cQuery += "        , COALESCE(SW7.W7_NCM   , ' ') "			                                + CRLF                
    _cQuery += "        , COALESCE(SW8.W8_TEC   , ' ') "			                                + CRLF                
    _cQuery += "     	, COALESCE(SW7.W7_HAWB  , ' ') "							                + CRLF                     
    _cQuery += "     	, COALESCE(SW7.W7_EX_NCM, ' ') "								            + CRLF                         
    _cQuery += "     	, COALESCE(SW8.W8_EX_NCM, ' ') "								            + CRLF                      
    _cQuery += "     	, COALESCE(SW7.W7_PO_NUM, ' ') "								            + CRLF                      
    _cQuery += "        , COALESCE(SB1.R_E_C_N_O_, 0 )    AS  NRECSB1 "					            + CRLF           
    _cQuery += "        , COALESCE(SW7.R_E_C_N_O_, 0 )    AS  NRECSW7 "			                    + CRLF           
    _cQuery += "        , COALESCE(SW8.R_E_C_N_O_, 0 )    AS  NRECSW8 "					            + CRLF    
    _cQuery += "        , '  '              AS  SEL_OK "				                            + CRLF       
    _cQuery += "        , ' '               AS  D_E_L_E_T_ "				                        + CRLF       
    _cQuery += "        , COALESCE(SW6.R_E_C_N_O_,0  )    AS  R_E_C_N_O_ "				            + CRLF        
    _cQuery += " FROM "+RetSqlName("SW6")+" SW6 "                                                   + CRLF                    
    _cQuery += " JOIN "+RetSqlName("SW7")+" SW7 "                                                   + CRLF 
    _cQuery += "   	ON  SW7.D_E_L_E_T_ = '  '  "					                                + CRLF                  
    _cQuery += "    AND SW7.W7_FILIAL   = '"+FwXFilial("SW7")+"' " 	                                + CRLF               
    _cQuery += "    AND SW7.W7_HAWB     =   SW6.W6_HAWB "   			                            + CRLF            
    _cQuery += "    AND SW7.W7_PO_NUM   = '"+_cProcessoDe+"' "		                                + CRLF             
    _cQuery += " JOIN "+RetSqlName("SW8")+" SW8 "                                                   + CRLF 
    _cQuery += "   	ON  SW8.D_E_L_E_T_ = '  '  "					                                + CRLF                  
    _cQuery += "    AND SW8.W8_FILIAL   = '"+FwXFilial("SW8")+"' " 	                                + CRLF               
    _cQuery += "    AND SW8.W8_HAWB     =   SW7.W7_HAWB "   			                            + CRLF            
    _cQuery += "    AND SW8.W8_INVOICE  =   SW7.W7_INVOICE "		                                + CRLF             
    _cQuery += "    AND SW8.W8_HAWB     =   SW7.W7_HAWB "   			                            + CRLF            
    //_cQuery += "    AND SW8.W8_EX_NCM   =   SW7.W7_EX_NCM "   			                            + CRLF            
    _cQuery += "    AND SW8.W8_PO_NUM   =   SW7.W7_PO_NUM "   			                            + CRLF            
    _cQuery += " LEFT JOIN  "+RetSqlName("SB1")+" SB1 "                                             + CRLF 
    _cQuery += "   	ON  SB1.D_E_L_E_T_  = '  '  "					                                + CRLF                  
    _cQuery += "    AND SB1.B1_FILIAL   = '"+FwXFilial("SB1")+"' " 	                                + CRLF               
    _cQuery += "    AND SB1.B1_COD      =   SW7.W7_COD_I "   			                            + CRLF            
    _cQuery += " WHERE SW6.D_E_L_E_T_   = '  ' "						                            + CRLF                   
    _cQuery += "    AND SW6.W6_FILIAL   = '"+FwXFilial("SW6")+"' " 	                                + CRLF              
    _cQuery += "    AND SW6.W6_PO_NUM   =   SW7.W7_PO_NUM " 	                                    + CRLF              
    _cQuery += "    AND SW6.W6_NF_ENT   = ' ' "                                                     + CRLF        
    _cQuery += "    AND SW6.W6_SE_NF    = ' ' "					                                    + CRLF                   
    _cQuery += "    AND SW6.W6_DT_NF    = ' ' "			                                            + CRLF                   
    _cQuery += "    AND (SB1.B1_POSIPI <> SW7.W7_NCM OR SB1.B1_POSIPI <> SW8.W8_TEC OR SB1.B1_COD IS NULL) "+ CRLF  
    _cQuery += " ORDER BY SB1.B1_COD, SW7.W7_PO_NUM "                                               + CRLF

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
    aRotina := {}
    ZEICF034BW(_cProcessoDe,  _cAliasPesq, _aBrwCab, _aSeek)

End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
    _oTable:Delete()
	Ferase(_cTable+GetDBExtension())
Endif      
Return Nil

/*/{Protheus.doc} ZPECF035BW
Visualizar Locação WIS
@author     DAC - Denilso 
@since      26/06/2023
@version    1.0
@obs        
/*/
Static Function ZEICF034BW(_cProcessoDe,  _cAliasPesq, _aBrwCab, _aSeek)
Local _cTitulo      := ""                                       As Character    
Local _oMarkBrw                                                 As Object
Local  _oSay                                                    As Object
Local _lRet                                                     As Logical 

Begin Sequence
    DbSelectArea(_cAliasPesq)
    (_cAliasPesq)->(DbSetOrder(1))
	(_cAliasPesq)->(DbGotop())   

    _cTitulo := "Registros com NCM Divergente - Processo "+_cProcessoDe
    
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
    _oMarkBrw:AddLegend( "EMPTY(B1_POSIPI)  "                               , "WHITE"	  , OemToAnsi("Produto não cadastrado")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI <> W7_NCM .AND. B1_POSIPI <> W8_TEC"    , "RED"       , OemToAnsi("Divergente em DI e Invoice")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI <> W7_NCM .AND. B1_POSIPI == W8_TEC"    , "BLUE"      , OemToAnsi("Divergente em DI ")  )  
    _oMarkBrw:AddLegend( "B1_POSIPI == W7_NCM .AND. B1_POSIPI <> W8_TEC"    , "YELLOW"    , OemToAnsi("Divergente em Invoice")  )  

	_oMarkBrw:bAllMark := { || FwMsgRun(,{ |_oSay| If(SetMarkAll( _oMarkBrw, _cAliasPesq, @_oSay ), _oMarkBrw:Refresh(.T.),_oMarkBrw:Refresh()) }, "Selecionando Registros", "Aguarde..."), _oMarkBrw:Refresh(.T.)  }

    //_oMarkBrw:AddButton("Atualizar NCM" , { || FwMsgRun(,{ | _oSay | _lRet := ZEICF034AT( @_oMarkBrw, _cAliasPesq, @_oSay) } , "Processando Registros "       , "Aguarde..."), If(_lRet,_oMarkBrw:End(),_oMarkBrw:Refresh())  },,,, .F., 2 )  
    //_oMarkBrw:AddButton("Atualizar NCM" , { || FwMsgRun(,{ | _oSay | _lRet := ZEICF034AT( @_oMarkBrw, _cAliasPesq, @_oSay) } , "Processando Registros "       , "Aguarde..."), If(_lRet,_oMarkBrw:End(),_oMarkBrw:Refresh())  },,,, .F., 2 )  
    ///_oMarkBrw:AddButton( "Sair"         , {|| If(FWAlertYesNo( "Sair da Seleção ?", 'ATENCAO' ),Self:End(),_oMarkBrw:Refresh())} )
    //_oMarkBrw:AddButton( "Sair", {|| Self:End()} )

    _oMarkBrw:AddButton("Atualizar NCM" , { ||;
	                                        FwMsgRun(,{ |_oSay| _lRet := ZEICF034AT( @_oMarkBrw, _cAliasPesq, @_oSay) }, "Aguarde Analisando Registros ", "Aguarde...") ,;
                                            If(_lRet, Self:End(), _oMarkBrw:Refresh() ) } ) 
    _oMarkBrw:AddButton( "Sair"         , {|| If(FWAlertYesNo( "Sair da Seleção ?", 'ATENCAO' ),Self:End(),_oMarkBrw:Refresh())} )

    _oMarkBrw:Activate()

End Sequence 
Return Nil


//Processar os registros selecionados no browse
Static Function ZEICF034AT( _oMarkBrw, _cAliasPesq, _oSay)
Local _lRet         := .T.                                              As Logical
Local _nPocessado 	:= 0                                                As Numeric
Local _nSelecionado	:= 0                                                As Numeric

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
            If AllTrim((_cAliasPesq)->B1_POSIPI) <> AllTrim((_cAliasPesq)->W7_NCM)  
			    _nSelecionado ++
                SW7->(DbGoto((_cAliasPesq)->NRECSW7))
                If AllTrim(SW7->W7_NCM) <> AllTrim((_cAliasPesq)->B1_POSIPI) .AND. RecLock( "SW7", .F. )  //PODE SER CHAMADO NOVAMANETE NO MESMO REGISTROS DEVIDO A PROCURA DO SW8
                    SW7->W7_NCM := (_cAliasPesq)->B1_POSIPI
                    SW7->(MsUnlock())
                Endif
            Endif     
            If AllTrim((_cAliasPesq)->B1_POSIPI) <> AllTrim((_cAliasPesq)->W8_TEC)
			    _nSelecionado ++
                SW8->(DbGoto((_cAliasPesq)->NRECSW8))
                If AllTrim(SW8->W8_TEC) <> AllTrim((_cAliasPesq)->B1_POSIPI) .AND. RecLock( "SW8", .F. )
                    SW8->W8_TEC := (_cAliasPesq)->B1_POSIPI
                    SW8->(MsUnlock())
                Endif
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






