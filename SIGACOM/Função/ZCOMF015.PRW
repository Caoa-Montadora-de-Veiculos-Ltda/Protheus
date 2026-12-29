/*Importar as bibliotecas*/
#INCLUDE "TOTVS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"

#DEFINE _cEol CHR(13)+CHR(10)  //final de linha

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZCOMF015
Rdmake     responsavel pela inclusão/visualização de historicos
@class        Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib        Nao Informado
@protected  Nao Informado
@author     DAC Denilso
@version    Nao Informado
@since      05/08/2019
@return        Logico
@sample     Nao Informado
@obs        Chamado pelo Ponto de Entrada MT120OK,MT11TOK e via menu
@project    CAOA
@menu       Nao Informado
@history
@history    18/11/2026 - Chamado 000983 - ApvAudiF15: cRevisObj só é usada quando existe (Desfazer Revisão estorna o pedido da medição sem a variável criada)
--------------------------------------------------------------------------------------*/
/*Iniciando sua função*/
User Function ZCOMF015( _cTpDoc, _nOpc, _lGeral,_cNum,_aHeadAux,_aColsAux,_lJobStart,_aEmpFil,_cFunOrig,_lInc,_lAlter,_cUser,_cMemo)
    Local _aArea 	    := IIF(_lJobStart,{},FWGetArea())
	Local _aMens        := {}
	Local _cTipo        := ""
    Local _lZCONF015    := IIF(_lJobStart,.T.,SuperGetMV( "CMV_COM003"  ,,.T.))  //parametro para habilitar/desabilitar funcionalidade
	Local _lJob         := GetRemoteType() == -1 // Verifica se é job
	Local _lNovo        := .F.
	Local _lCopia       := .F.
	Local _lRet         := .T.
	Local _nPos
	Local _cMsg
	Local _cAlias
	Local _cDoc
	Local _nTipo
	Local cMensage := ""
    Local cQry          := ""
    Local cAlQry        := IIF(_lJobStart,' ',GetNextAlias())
    //Local _cMotivo      := Space(10)

    Private _lCtr
	Private lIsBlind  := .F.
	Private _cUsuario := Space(8)
	Private _cMotivo  := ""
	Private lRevisao    := .F.
	Default _lGeral    := .F.
	Default _lJobStart := .F.
	Default _cNum      := ""
	Default _aHeadAux  := {}
	Default _aColsAux  := {}
	Default _aEmpFil   := {"",""}
	Default _cFunOrig   := FunName()
	Default _lInc       := .T.
	Default _lAlter     := .T.
	Default _cUser      := space(8)
	Default _cMemo   := space(255)
    //Caso seja envio por JOB não continuar

    If _lJobStart
        Conout("**************** STARTJOB -- ZCOMF015 ************")
        // Trecho descontinuado BSO MigCli
        //RpcSetType(3)
        RpcSetEnv(_aEmpFil[1],_aEmpFil[2])
        //RpcClearEnv()

        Private aHeader     := aClone(_aHeadAux)
        Private aCols       := aClone(_aColsAux)
        Private INCLUI      := _lInc
        Private ALTERA      := _lAlter

        _cUsuario   := _cUser
        lIsBlind := .T.
        _cMotivo := _cMemo
        _lZCONF015  := SuperGetMV( "CMV_COM003"  ,,.T.)  //parametro para habilitar/desabilitar funcionalidade
        cAlQry      := GetNextAlias()
        _aArea      := FWGetArea()
        if INCLUI .and. ALTERA
            Conout("Exite problemas na chamada da função ZCOMF015, contatar admnistrador do Sistema")
        FWRestArea(_aArea)
            Return
        EndIF
    Else
        _cUsuario := RETCODUSR()
    EndIf
    If _lJob .and. !lIsBlind
        FWRestArea(_aArea)
        Return _lRet
    Endif

    //_lZCONF015    := SuperGetMV( "CMV_COM003"  ,,.T.)  //parametro para habilitar/desabilitar funcionalidade
    //Caso esteja desabilitado parametro
    If !_lZCONF015
        FWRestArea(_aArea)
        Return _lRet
    Endif
	If _lZCONF015
	    If Valtype(_cTpDoc) <> "C" .or. Valtype(_nOpc) <> "N"
	        cMensage := "Exite problemas na chamada da função ZCOMF015, contatar admnistrador do Sistema"
	        if lIsBlind
	            Conout(cMensage)
	        Else
	            Msgalert(cMensage)
	        EndIf
	        _lRet := .F.
			FWRestArea(_aArea)
	        Return _lRet
	    Endif

	    If _nOpc == 3  //Inclusão sempre sera novo
	        _lNovo := .T.
	    EndIf

	    If lIsBlind
	        GetTab(_cTpDoc,_cNum)
	    endIf

      	DBSELECTAREA('SZH')  //Tabela de auditoria Solicitação de Compras e Pedido de Compras
    	If _cTpDoc == "PC"
        	_cAlias     := "SC7"
        	//_cTipo      := "PC"
        	//Necessario fazer esta validação se não deveria ser validada em cada ponto de entrada de acordo com a chamada da função para diferenciar pedido de AE
        	_nTipo      := If( Type("M->C7_TIPO") <> "U" , M->C7_TIPO, SC7->C7_TIPO)
        	_cTipo      := If( _nTipo == 2 , "AE","PC")
        	_cDoc       := If(Type("cA120Num") == "C" .and. !Empty(cA120Num), cA120Num,SC7->C7_NUM)  //SC7->C7_NUM
            //Gilvan - Garantir a geração do numero do pedido de compra na tabela SZH quando chamado por startjob - Chamado 000168
            If Empty(_cDoc) .AND. lIsBlind
                _cDoc := _cNum
            EndIF

	    ElseIf _cTpDoc == "AE"
	        //_cAlias     := "SC7"
	        //Necessario fazer esta validação se não deveria ser validada em cada ponto de entrada de acordo com a chamada da função para diferenciar pedido de AE
	        _nTipo      := If( Type("M->C7_TIPO") <> "U" , M->C7_TIPO, SC7->C7_TIPO)
	        _cTipo      := If( _nTipo == 2 , "AE","PC")
	        _cTipo      := "AE"
	        _cDoc       := If(Type("cA120Num") == "C" .and. !Empty(cA120Num), cA120Num,SC7->C7_NUM)  //SC7->C7_NUM
	    ElseIf _cTpDoc == "SC"
	        _cAlias     := "SC1"
	        _cTipo      := "SC"
	        _cDoc       := If(Type("cA110Num") == "C" .and. !Empty(cA110Num),cA110Num,SC1->C1_NUM)   //SC1->C1_NUM
	    ElseIf _cTpDoc == "CP"
	        _cAlias     := "SC3"
	        _cTipo      := "CP"
	        _cDoc       := If(Type("cA125Num") == "C" .and. !Empty(cA125Num),cA125Num,SC3->C3_NUM)   //SC3->C3_NUM
	        Elseif _cTpDoc == "CT"
	            _cAlias 	:= "CN9"
	            _cTipo      := "CT"
	            _cDoc       := _cNum
	    Endif

	    //Na inclusão pode não estar gravado o tipo da AE
	    If _lNovo .and. _cTipo == "PC" .and. _cFunOrig == "MATA122"
	        _cTipo      := "AE"
	    EndIf

	    //Quando for consulta chamada no menu  irá desprezar a carga de dados das variaveis e ira carregar os dados existentes na bas
	    If _lGeral
	        If Type("_cDoc") == "U" .or. Empty(_cDoc)
	            If _cTipo == "SC"
	                _cDoc := SC1->C1_NUM
	            ElseIf _cTipo $ "CP"
	                _cDoc := SC3->C3_NUM
	            ElseIf _cTipo $ "PC_AE"
	                _cDoc := SC7->C7_NUM
	            Endif
	        Endif
	        VisMotiF15( _cDoc, _cTipo, _lGeral )
            FWRestArea(_aArea)
	        Return _lRet
	    Endif

	      //Se retornar falso existem erros não prosseguir
	    _lRet := VerAudiF15( _cAlias, _cTipo, _lNovo, _lCopia, @_aMens, _nOpc)
	    //Não retornou nenhuma mensagem para gravar ou mostrar pode sair
	    If Len(_aMens) == 0
            FWRestArea(_aArea)
	        Return _lRet
	    Endif
	    //Existe erro mostrar e sair não gravar estes erros
	    If !_lRet
	        _cMsg := ""
	        For _nPos := 1 To Len(_aMens)
	            _cMsg := _aMens[_nPos]+_cEol
	        Next
	        If  !IsBlind
	            Msgalert(_cMsg)
	        Else

	            Conout(_cMsg)
	            Conout("****************** END JOB ***********************")
	        EndIf
            FWRestArea(_aArea)
	        Return _lRet
	    Endif
        U_ApvAudiF15(_aMens,_cDoc,_cTipo,/*_lGeral*/,_cMemo,_lCtr)
    EndIf

    If  _cTpDoc == "PC" .And. _nOpc == 5 //.and. _nOpcA == 1 cleyton
        cQry      := "SELECT R_E_C_N_O_ AS RECNO FROM "+RetSqlName("SC7")+" WHERE C7_NUM = '"+_cNum+"' AND C7_FILIAL = '"+xFilial("SC7")+"' AND D_E_L_E_T_ = '*' "
        DbUseArea( .T., "TOPCONN", TcGenQry(,,cQry), cAlQry, .T., .T. )
        (cAlQry)->(dbGoTop())
        While (cAlQry)->(!Eof())
            SC7->(dbGoTo((cAlQry)->RECNO))
                //Filial, SC, Item, Produto, Status, Motivo, Observ(memo)
                U_GRVMOVSC(SC7->C7_FILIAL,SC7->C7_NUMSC,SC7->C7_ITEMSC,SC7->C7_PRODUTO,"Pedido "+SC7->C7_NUM+" Eliminado",_cMemo,_cMemo,_cUser)
            (cAlQry)->(dbSkip())
        EndDo
        (cAlQry)->(dbCloseArea())
    EndIf

    FWRestArea(_aArea)
    Conout("****************** END JOB ***********************")
Return _lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} VerAudiF15
Verificar as diferenças doc campos para ver se gerara ou não dados para auditoria gravada em tabela especifica
@author DAC denilso.carvalho
@since 28/02/2020
@version 1.0
@Obs        DAC Denilso 25/08/2020
            - Numero do item alterado para não aparecer o item quando da inclusão solicitado Douglas - DAC 25/08/2020
/*/
//-------------------------------------------------------------------
Static  Function VerAudiF15( _cAlias, _cTipo, _lNovo, _lCopia,_aMens,_nOpc)

    Local _lRet     := .T.
    Local _nCol     := Len(aHeader) -2  //retirado alias e numero de registro
    Local _nPosItem := aScan(aHeader,{|x|  '_ITEM' $ AllTrim(x[2]) })
    Local _nCount
    Local _cVarMem
    Local _cVarTit
    Local _nReg
    Local _cVar1
    Local _cVar2
    Local _nPos
    Local cMensage := ""

    If _nPosItem == 0
        cMensage := "Exite problemas na chamada da função ZCOMF015/VerAudiF15 não localizou campo item, contatar admnistrador do Sistema"
        If IsBlind
            Conout(cMensage)
        Else
            Msgalert(cMensage)
        EndIf

        Return _lRet
    EndIf

    //Id 916 - Na inclusão apenas gerar uma linha na trilha
    If _lNovo
        AAdd(_aMens,    {"INCLUSÃO DE REGISTRO",;       //
                        "",;                            //numero do item
                        0, ;                            //Registro do item
                        "I", ;                          //Tipo de Operação
                        "", ;                           //Campo
                        "", ;                           //Conteudo anterior
                        "", ;                           //Conteudo Alterado
                        "" ;                            //Conteudo Titulo
            })
    Else
        DbSelectArea(_cAlias)

        //Validar os Cabeçalhos
        For _nPos := 1 To _nCol  //Len(aHeader)
            _cVarTit := AllTrim(aHeader[_nPos,1])
            _cVarMem := AllTrim(aHeader[_nPos,2])
            If !(FwSX3Util():SeekX3File(_cVarMem))
                AAdd( _aMens,{  "Não localizado campo "+_cVarMem+" no dicionario de dados, verificar com administrador do Sistma !",;
                                IIf(_nCount > 0, aCols[_nCount,_nPosItem], ""),;     //numero do item
                                IIf(_nCount > 0, aCols[ _nCount, _nCol + 2 ], 0);  //Registro do item
                    })
                Return .F.
            EndIf

            //Caso seja um campo visual não validar
            If GetSX3Cache(_cVarMem, "X3_CONTEXT") == "V" //SX3->X3_CONTEXT == "V"
                Loop
            EndIf

            For _nCount := 1 To Len(aCols)   //nao verificar os ultimos registros os mesmos são referencias
                _nReg := aCols[ _nCount, _nCol + 2 ]  //numero de registro na tabela
                If _nReg == 0
                    If _nPos == _nPosItem  //somente para passar uma vez quando de inclusão de item
                        AAdd( _aMens,{   "Inclusão de novo Item ",;                         //
                                        aCols[_nCount,_nPosItem],;                          //numero do item   //Space(Len(aCols[_nCount,_nPosItem])) //alterado conforme douglas DAC 31/08/2020
                                        aCols[ _nCount, _nCol + 2 ], ;                      //Registro do item
                                        "I", ;                                              //Tipo de Operação
                                        _cVarMem, ;                                         //Campo
                                        "", ;                                               //Conteudo anterior
                                        "", ;                                               //Conteudo Alterado
                                        _cVarTit ;                                          //Conteudo Titulo
                                    })
                                    //aCols[_nCount,_nPosItem],;     //numero do item
                    EndIf
                    Loop  //não passar se não ira emitir varias msg
                EndIf
                //Verifica se item foi deletado
                If _nReg > 0  .and. aCols[ _nCount, _nCol + 3 ]
                    If _nPos == _nPosItem  //somente para passar uma vez quando de inclusão de item
                        AAdd( _aMens,{   "Exclusão de Item ",;                         //
                                        aCols[_nCount,_nPosItem],;                          //numero do item   //Space(Len(aCols[_nCount,_nPosItem])) //alterado conforme douglas DAC 31/08/2020
                                        aCols[ _nCount, _nCol + 2 ], ;                      //Registro do item
                                        "E", ;                                              //Tipo de Operação
                                        _cVarMem, ;                                         //Campo
                                        "", ;                                               //Conteudo anterior
                                        "", ;                                               //Conteudo Alterado
                                        _cVarTit ;                                          //Conteudo Titulo
                                    })
                    EndIf
                    Loop  //não passar se não ira emitir varias msg
                EndIf

                (_cAlias)->(DbGoto(_nReg))
                If (_cAlias)->(FieldGet(FieldPos(_cVarMem))) <> aCols[_nCount,_nPos]
                    If ValType(aCols[_nCount,_nPos]) == "N"
                        If _cAlias == "SC3"
                            _cVar1 := AllTrim(Str(aCols[_nCount,_nPos]))
                            _cVar2 := AllTrim(Str((_cAlias)->(FieldGet(FieldPos(_cVarMem)))))
                        else
                            _cVar1 := AllTrim(Str((_cAlias)->(FieldGet(FieldPos(_cVarMem)))))
                            _cVar2 := AllTrim(Str(aCols[_nCount,_nPos]))
                        EndIf
                    ElseIf ValType(aCols[_nCount,_nPos]) == "D"
                        _cVar1 := DtoC((_cAlias)->(FieldGet(FieldPos(_cVarMem))))
                        _cVar2 := DtoC(aCols[_nCount,_nPos])
                    ElseIf ValType(aCols[_nCount,_nPos]) == "L" .and. aCols[_nCount,_nPos]
                        _cVar1 := "Falso"
                        _cVar2 := "Verdadeiro"
                    ElseIf ValType(aCols[_nCount,_nPos]) == "L" .and. !aCols[_nCount,_nPos]
                        _cVar1 := "Verdadeiro"
                        _cVar2 := "Falso"
                    Else
                        _cVar1 := AllTrim((_cAlias)->(FieldGet(FieldPos(_cVarMem))))
                        _cVar2 := AllTrim(aCols[_nCount,_nPos])
                    EndIf
                    If AllTrim(_cVarMem) <> 'CNB_DTANIV'
                        _cMens := "Alteração do campo "+ AllTrim(FWX3Titulo(_cVarMem)) +" "+ _cEol +;
                                "Antes : "  + _cVar1 +" "+ _cEol +;
                                "Depois: "  + _cVar2 +" "+ _cEol
                        AAdd( _aMens,{   _cMens,;
                                        aCols[ _nCount,_nPosItem ],;   //numero do item
                                        aCols[ _nCount, _nCol + 2 ], ;  //Registro do item
                                        "A", ;                          //Tipo de Operação
                                        _cVarMem, ;                     //Campo
                                        _cVar1, ;                       //Conteudo anterior
                                        _cVar2, ;                       //Conteudo Alterado
                                        _cVarTit ;                      //Conteudo Titulo
                                    })
                    EndIf
                EndIf
            Next _nCount
        Next _nPos
    EndIf

    //somente alteração ou exlusão para validar o cabeçalho
    If _nOpc == 4  .or. _nOpc == 5
        //verificar divergências gravar de cabeçalho para gravação
        CarrMatF15(@_aMens, _cTipo, StrZero(0,Len(SZH->ZH_ITEM)), 0, _nOpc)
    EndIf

Return _lRet

//========================================================================
//Efetua a validação das variaveis de memoria existentes na SC ou  Pedido

Static Function CarrMatF15(_aMens, _cTipo, _cNumIt, _nRegistro, _nOpc)
Local _aMat := {}
Local _cMens
Local _cVar
Local _cVar1
Local _cVar2
Local _cVarMem
Local _cVarTit
Local _nPos
Local _lVar
Local cMensage := ""

    //Verifica se ocorreu deleção
    If _nOpc == 5  //deleção
        _cMens :=   "Exclusão  "+ If(_cTipo=="SC","Solicitação Compras",;
                                  If(_cTipo=="PC","Pedido de Compras",;
                                  If(_cTipo=="AE","Autorização de Entrega",;
                                  If(_cTipo=="CP","Contrado Parceria",;
                                  "Não definido Tipo "+_cTipo))))
        AAdd( _aMens, {     _cMens,;
                            _cNumIt,;       //numero do item
                            _nRegistro, ;   //Registro do item
                            "E", ;          //Tipo de Operação
                            "*", ;          //Campo
                            "", ;           //Conteudo anterior
                            "", ;           //Conteudo Alterado
                            "*" ;           //Conteudo Titulo
                      })
        Return Nil
    EndIf

    //Funcionalidade responsavel por carregar as variaveis e campos que serão testados de acordo com o tipo de documento
    _aMat := carregaF15(_cTipo)
    If Len(_aMat) == 0
        cMensage := "Exite problemas na chamada da função ZCOMF015 não conseguiu montar os campos, contatar admnistrador do Sistema"
        If lIsBlind
            Conout(cMensage)
        Else
            Msgalert(cMensage)
        EndIf

        Return Nil
    EndIf

    //Efetua a validação das variaveis de memoria existentes na SC ou  Pedido
    For _nPos := 1 To Len(_aMat)
        //Verifica se existe o campo no dicionarios
        If Type(_aMat[_nPos,1]) == Nil
            Loop
        EndIf
        If FieldPos(_aMat[_nPos,1]) == 0
            Loop
        Endif
        _cVar       := FieldGet(FieldPos(_aMat[_nPos,1]))
        _cVarTit    := _aMat[_nPos,1]
        _cVarMem    := _aMat[_nPos,1]
        If _cVar == Nil
            Loop
        Endif
        If ValType(_cVar) == "N"
            _cVar1 := AllTrim(Str(_cVar))
            //necessario fazer esta condição devido ao processo possuir problemas com trocas de campos que ainda não foram corrigidas possuem tipo diferente
            If ValType(_aMat[_nPos,2]) <> "N"
                _cVar2 := 0
            Else
                _cVar2 := AllTrim(Str(_aMat[_nPos,2]))
            Endif
        ElseIf ValType(_cVar) == "D"
            _cVar1 := DtoC(_cVar)
            _cVar2 := DtoC(_aMat[_nPos,2])
        ElseIf ValType(_cVar)  == "L"
            If _cVar
                _cVar1 := "Verdadeiro"
            Else
                _cVar1 := "Falso"
            EndIf
            _lVar := _aMat[_nPos,2]
            If _lVar
                _cVar2 := "Verdadeiro"
            Else
                _cVar2 := "Falso"
            EndIf
        Else
            _cVar1 := AllTrim(_cVar)
            _cVar2 := AllTrim(_aMat[_nPos,2])
        Endif
        //se ocorrerem digergencias guardar mensagem para ser mostrada na tela

        If _cVar1 <> _cVar2 .or. _cVar2 <> _cVar1  //necessario pois se perde quanto ao tamanho do cmapo em alguns casos DAC 24/08/2020
            _cMens :=   "Alteração do campo "+AllTrim(FWX3Titulo(_aMat[_nPos,1])) +" "+ _cEol +;
                        "Antes : "  + _cVar1 +" "+ _cEol +;
                        "Depois: "  + _cVar2 +" "+ _cEol
            AAdd( _aMens, {     _cMens, ;
                                _cNumIt, ;                      //numero do item
                                _nRegistro, ;                   //Registro do item
                                "A", ;                          //Tipo de Operação
                                _cVarMem, ;                     //Campo
                                _cVar1, ;                       //Conteudo anterior
                                _cVar2, ;                       //Conteudo Alterado
                                _cVarTit;                        //Conteudo Alterado
                          })
        Endif
    Next _nPos

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} ApvAudiF15
Carregar informações processadas para mostrar na tela e solicitar a informação do Motic
@author DAC denilso.carvalho
@since 05/03/2020
@version 1.0
/*/
//-------------------------------------------------------------------
User Function ApvAudiF15(_aMens, _cDoc, _cTipo, _lGeral,_cMemo,_lCtr)

	Local _aMotivo  := {}
	Local _aCab     := {}
    Local _cMotivo  := Space(10)
	Local _lRet     := .T.
	Local _nPos
	Local _cItem
	Local _cRevisao
	//Local _cUsuario
	Local _cData
	Local _cHora

	Default _lGeral := .F.
    Default _lCtr   := .F.

    // Tratametos especificos da chamada via rotina CNTA300
    If IsInCallStack("CNTA300") .AND. _lCtr
        _cUsuario := RETCODUSR()
        lIsBlind  := .F.
        _cDoc     := Substr(_cDoc,7,9)
    else
        _cUsuario := RETCODUSR()
        lIsBlind  := .F.
    EndIF

    For _nPos := 1 To Len(_aMens)
        //If _lGeral  //Quando esta sendo perquisado(menu Hitorico) e não incluido historico
        //    //Criar select com dados
        //Else
            _aCab     := {}
            _cItem    := _aMens[_nPos,02]
            If _lGeral
                _cRevisao   := _aMens[_nPos,08]   //quando for para mostrar todos o array tem um campo a mais que indica a revisão
                _cMotivo    := _aMens[_nPos,09]
                _cUsuario   := _aMens[_nPos,10]
                _cData      := _aMens[_nPos,11]
                _cHora      := _aMens[_nPos,12]
            Else
                //Chamado 000983 - no Desfazer Revisão (CNTA300) o estorno da medição exclui o pedido (MATA120 > MT120FIM > ZCOMF015)
                //e a cRevisObj não foi criada: "variable does not exist CREVISOBJ". Sem a variável, usa a revisão zerada, como fora do CNTA300.
                _cRevisao   := IIF(IsInCallStack("CNTA300") .And. Type("cRevisObj") == "C",cRevisObj /*"000"*/,StrZero(0,Len(SZH->ZH_REVISAO)))
                //_cUsuario   := RETCODUSR()
                _cData      := Date()
                _cHora      := Time()
                _cMotivo    := _cMemo
            Endif
            AAdd(_aCab  ,{ "ZH_ORIGEM"      , _cTipo                ,/*tamanho*/,.T. /*mostrar browse*/})
//	SZH->ZH_DOCTO   :=  Substr(cNumCnt,7,9)
//            AAdd(_aCab  ,{ "ZH_DOCTO"       , _cDoc                 ,/*tamanho*/,.T.})
            AAdd(_aCab  ,{ "ZH_DOCTO"       , Right(_cDoc,9)     ,/*tamanho*/,.T.})  // 000680
            AAdd(_aCab  ,{ "ZH_ITEM"        , _cItem                ,/*tamanho*/,.T.})
            AAdd(_aCab  ,{ "ZH_REVISAO"     , _cRevisao             ,/*tamanho*/,.T.})
            AAdd(_aCab  ,{ "Ajustes"        , _aMens[_nPos,01]      ,50         ,.T.})      //ZH_AJUSTE
            AAdd(_aCab  ,{ "ZH_OPER   "     , _aMens[_nPos,04]      ,/*tamanho*/,.F.})
            AAdd(_aCab  ,{ "ZH_CAMPO  "     , _aMens[_nPos,05]      ,/*tamanho*/,.F.})
            AAdd(_aCab  ,{ "ZH_INFOANT"     , _aMens[_nPos,06]      ,/*tamanho*/,.F.})
            AAdd(_aCab  ,{ "ZH_INFATUA"     , _aMens[_nPos,07]      ,/*tamanho*/,.F.})
            AAdd(_aCab  ,{ "ZH_TITULO "     , _aMens[_nPos,05]      ,/*tamanho*/,.F.})
            AAdd(_aCab  ,{ "ZH_MOTIVO"      , _cMotivo              ,/*tamanho*/,.T.})
            // Trecho descontinuado BSO MigCli
            /*
            AAdd(_aCab  ,{ "Usuário"        , UsrRetName(_cUsuario) ,30         ,.T.})
            AAdd(_aCab  ,{ "Nome Usuário"   , UsrFullName(_cUsuario),40         ,.T.})
            */
            AAdd(_aCab  ,{ "Usuário"        , GetUsrRetName(_cUsuario) ,30         ,.T.})
            AAdd(_aCab  ,{ "Nome Usuário"   , GetUsrFullName(_cUsuario),40         ,.T.})
            AAdd(_aCab  ,{ "ZH_DATAI"       , _cData                ,/*tamanho*/,.T.})
            AAdd(_aCab  ,{ "ZH_HORAI"       , _cHora                ,/*tamanho*/,.T.})
            AAdd(_aCab  ,{ "ZH_NUMREG"      , _aMens[_nPos,3]       ,/*tamanho*/,.T.})

            AAdd(_aMotivo,_aCab)

        //Endif
    Next

    If IsInCallStack("CNTA300")
        //Id 640 - variável modificada de lAditivo para lRevisão pois todas as revisões devem ter esse comportamento
        If Len(_aMotivo) > 0 .and. ( lRevisao .or. !INCLUI)  //acrescentado conforme solicitação Douglas não mostrar tela quando da inclusão
	        //funcao responsavel por montar tela para a confirmação dos dados de auditoria com um motiva previamente descrito pelo usuário
	        if !lIsBlind
	            _lRet := TelAudiF15( _aMotivo, @_cMotivo, _lGeral)
	        Else
	            _lRet := .T.
	        EndIf
    	Endif

    else
        //acrescentado conforme solicitação Douglas não mostrar tela quando da inclusão
        If !(FwIsInCallStack("U_MT120FIM")) .And. Len(_aMotivo) > 0 .and. !INCLUI
            //funcao responsavel por montar tela para a confirmação dos dados de auditoria com um motiva previamente descrito pelo usuário
            if !lIsBlind
                If /*!Empty(_cMotivo) .And.*/ !ALTERA   //000734_4
                    _lRet := TelAudiF15( _aMotivo, @_cMotivo, _lGeral)
                EndIf
            Else
                _lRet := .T.
            EndIf
        Endif
    Endif

    If !_lGeral .and. _lRet  //_lGeral indica somente a visualização
        If INCLUI
            If !lRevisao
                _cMotivo := "INCLUSAO DE REGISTRO"
            EndIf
        Endif
        GrvAudiF15(_aMens,_cDoc,_cTipo,_cMotivo)
    Endif

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} GrvAudiF15
Gravar dados na tabela SZH referente ao historico
@author DAC denilso.carvalho
@since 05/03/2020
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function GrvAudiF15(_aMens,_cDoc,_cTipo,_cMotivo)
    Local _lRet         := .T.
//    Local _lNovo        := .T.
    Local _cAliasTab    := ""
    Local _cRevisao
	Local _cItem
	Local _nPos

    If ! _cTipo == "CT"
        _cAliasTab    := GetNextAlias()
    BeginSql Alias _cAliasTab
           SELECT MAX(SZH.ZH_REVISAO) AS REVISAO
        FROM %Table:SZH%  SZH
        WHERE     SZH.ZH_FILIAL = %xFilial:SZH%
            AND SZH.ZH_ORIGEM = %Exp:_cTipo%
            AND SZH.ZH_DOCTO  = %Exp:_cDoc%
            AND SZH.%notDel%
    EndSQL

    If (_cAliasTab)->(!EOF())
        _cRevisao := (_cAliasTab)->REVISAO
        Else
            _cRevisao := Strzero(0,Len(SZH->ZH_REVISAO))
    Endif
    //A revisão será sempre a mesma para a operação em curso
    _cRevisao       := soma1(_cRevisao)
    Else
        _cRevisao       := cRevisObj
    Endif
    For _nPos := 1 To Len(_aMens)
        _cItem          :=  _aMens[_nPos,2]
        RecLock( "SZH", .T. /*_lNovo*/)
        SZH->ZH_FILIAL  :=  XFilial("SZH")
        SZH->ZH_ORIGEM  :=  _cTipo
        SZH->ZH_DOCTO   :=  Right(_cDoc,9)
        SZH->ZH_ITEM    :=  _cItem
        SZH->ZH_REVISAO :=  _cRevisao
        SZH->ZH_OPER    :=  _aMens[_nPos,4]
        SZH->ZH_CAMPO   :=  _aMens[_nPos,5]
        SZH->ZH_INFOANT :=  _aMens[_nPos,6]
        SZH->ZH_INFATUA :=  _aMens[_nPos,7]
        SZH->ZH_TITULO  :=  Upper(FWX3Titulo(_aMens[_nPos,5]))  //_aMens[_nPos,8] trazer o título do campo
        SZH->ZH_MOTIVO  :=  Upper(AllTrim(_cMotivo))
        SZH->ZH_NUMREG  :=  _aMens[_nPos,3]
        SZH->ZH_CODUSU  :=  _cUsuario//RETCODUSR()
        SZH->ZH_DATAI   :=  Date()
        SZH->ZH_HORAI   :=  Time()
        SZH->(MsUnlocK())
    Next
//If Select(_cAliasTab) <> 0 ; (_cAliasTab)->(DbCloseArea()) ; Ferase(_cAliasTab+GetDBExtension()) ; EndIf
If ! Empty(_cAliasTab) ; (_cAliasTab)->(DbCloseArea()) ; EndIf

Return _lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} TelAudiF15
Gravar dados na tabela SZH referente ao historico
@author DAC denilso.carvalho
@since 05/03/2020
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function TelAudiF15(_aMotivo,_cMotivo,_lGeral)

	Local _lRet            := .T.
	Local _aItem        := {}
	Local _aCab            := {}
	Local _aGrava         := {}
	Local _aItemNovo     := {}
	Local _aButtons        := {}
	Local _aInfo
	Local _aPosObj

	Local _aCoors
    Local _oDlgAud
	Local _nPos
	Local _nPos2
	Local _oFWLayer
	Local _oPanelUp
	Local _oPanelDown
	Local _aSize
	Local _oLbx
	Local _aObjects
	Local _cCab
	Local _aPict
	Local _aTam

	Local _oFontCN10     := TFont():New("Courier New",10,0)
	Local _oFontT12        := TFont():New("Tahoma",,-12,.T.,.T.)
	Local _oAzul        := LoadBitmap(GetResources(),'br_azul')
	Local _oVerde       := LoadBitmap(GetResources(),'br_verde')
	Local _oVermelho    := LoadBitmap(GetResources(),'br_vermelho')
	Local _oCinza       := LoadBitmap(GetResources(),'br_cinza')
    Local _oAmarelo     := LoadBitmap(GetResources(),'br_amarelo')

    //Caso seja revisão default vazio. Caso venha preenchido, mantém.
    If FwIsInCallStack("Cn300Rev")
        Default _cMotivo := ""
    // Tratametos especificos da chamada via rotina CNTA300
    ElseIf !(IsInCallStack("CNTA300"))
		Default _cMotivo := SZH->ZH_MOTIVO
		Default _lGeral  := .F.
    EndIf

    // Trecho descontinuado BSO MigCli
    //SX3->(DbSetOrder(2))
    //Prepara array para visualização
    _aCab  := {}
    _aItem := {}
    _aPict := {}
    _aTam  := {}
//status
 //   Aadd(_aCab ,"St")
 //   Aadd(_aPict,"")
 //   Aadd(_aTam ,2)
    For _nPos := 1 To Len(_aMotivo)
        _aGrava     := _aMotivo[_nPos]
        _aItemNovo     := {}
        //AAdd(_aItemNovo,"")   //ID108
        For _nPos2 := 1 To Len(_aGrava)
            //Verifica se mostrara no browse dados sobre o campo
            If Len(_aGrava[_nPos2]) > 3 .and. ValType(_aGrava[_nPos2,4]) == "L" .and. !_aGrava[_nPos2,4]
                Loop
            EndIf
            If _nPos == 1  //primeira vez gravo acab adiciono cabeçalho
                _cCab := FWX3Titulo(_aGrava[_nPos2,01])
                //para campos que não estão no dicionário
                If !Empty(_cCab)
                    Aadd(_aCab,FWX3Titulo(_aGrava[_nPos2,01]))
                Else
                    Aadd(_aCab,_aGrava[_nPos2,01])
                Endif
                   Aadd(_aPict,PictMotF15(_aGrava[_nPos2,01],_aGrava[_nPos2,02]))
                Aadd(_aTam ,TamMoTF15(_aGrava,_nPos2,01))
            EndIf
            AAdd(_aItemNovo,_aGrava[_nPos2,02])
        Next
        AAdd(_aItem,_aItemNovo)  //adiciono itens
    Next
///    aSort(_aItem,,,{|x,y| x[5]+x[4] < y[5]+y[4] })
//    aSort(_aItem,,,{|x,y| strzero(x[12])+x[05]+x[04] < strzero(y[12])+y[05]+y[04] })
//    aSort(_aItem,,,{|x,y| dtos(x[10])+x[11]+strzero(x[12])+x[05]+x[04] < dtos(y[10])+y[11]+strzero(y[12])+y[05]+y[04] })
    aSort(_aItem,,,{|x,y| dtos(x[09])+x[10]+strzero(x[11])+x[04]+x[03] < dtos(y[09])+y[10]+strzero(y[11])+y[04]+y[02] })

    //quando não for revisão sempre zera, assim como já estava anteriormente
    If !(FwIsInCallStack("Cn300Rev"))
    	_cMotivo := ""
    EndIf
     _aCoors  := FwGetDialogSize( oMainWnd )
    _aCoors[1] += 100
    _aCoors[2] += 100
	_aCoors[3] -= 020
    _aCoors[4] -= 300
    //DEFINE MSDIALOG oDlg TITLE cTitulo FROM 000,000 TO 080,300 PIXEL
	Define MsDialog _oDlgAud Title "Historico de Alteracoes" From _aCoors[1], _aCoors[2] To _aCoors[3], _aCoors[4] Pixel STYLE DS_MODALFRAME

    _oFWLayer := FWLayer():New()
	_oFWLayer:Init( _oDlgAud, .F., .T. )

    // Painel Superior
    _oFWLayer:AddLine( 'UP', If(_lGeral,80,50), .F. )
    _oFWLayer:AddCollumn( 'ALL', 100, .T., 'UP' )
    _oPanelUp     := _oFWLayer:GetColPanel( 'ALL', 'UP' )
    //aRotina     := {}

    _aSize := MsAdvSize(,.F.,400)
    _aObjects := {}

    AAdd( _aObjects, { 100, 100, .T., .T. } )
    AAdd( _aObjects, { 10,   10, .T., .T. } )

    _aInfo := { _aSize[ 1 ], _aSize[ 2 ], _aSize[ 3 ], _aSize[ 4 ], 3, 3 }
    _aPosObj := MsObjSize( _aInfo, _aObjects,.T.)

    _oLbx  := TWBrowse():New( _aPosObj[1,1]+5, _aPosObj[1,2], _aPosObj[1,4], _aPosObj[1,3],/*bLine*/  , ;
                            /*aHeaders*/, _aSize, _oPanelUp , /*cField*/   , /*uValue1*/  , /*uValue2*/ , ;
                            /*bChange*/ , /*bLDblClick*/    , /*bRClick*/  , _oFontCN10   , /*oCursor*/ , ;
                            /*nClrFore*/, /*nClrBack*/      , /*cMsg*/     , .F.          , /*cAlias*/  , ;
                            .T.         , /*bWhen*/         , .F.          , /*bValid*/   , /*lHScroll*/, ;
                            /*lVScroll*/)
    //Montar campos para o Browse
       For _nPos := 1 To Len(_aCab)
        AddColBrw(@_oLbx,_nPos, _aCab,_aItem, _aPict,_aTam,_oAzul,_oVerde,_oVermelho,_oCinza, _oAmarelo)
    Next _nPos

    _oLbx:SetArray(_aItem)
    _oLbx:SetFocus()
    _oLbx:Refresh()
    _oLbx:align:= CONTROL_ALIGN_ALLCLIENT
    _oLbx:bLDblClick   := {|| VMotAudit(_oLbx,_aItem) }

    If !_lGeral
        // Painel Inferior
        _oFWLayer:addLine( 'DOWN', 50, .F. )
        _oFWLayer:AddCollumn( 'CASOS',  100, .T., 'DOWN' )
        _oPanelDown := _oFWLayer:GetColPanel( 'CASOS', 'DOWN' )
	    TSay():New( 005,010,{||OemToAnsi("Motivo do Procedimento ?")},_oPanelDown,,_oFontT12,.F.,.F.,.F.,.T.,CLR_BLACK)
          _oMotivo := tMultiget():create( _oPanelDown, {| u | if( pCount() > 0, _cMotivo := u, _cMotivo ) },;
	  	    										 15, 03, 450, 50, _oFontT12, , , , , .T. )
    Endif

	_oDlgAud:lEscClose := .F.  //não permitir ESC
	ACTIVATE MSDIALOG _oDlgAud CENTERED ON INIT EnchoiceBar(_oDlgAud,{|| _nOpc := 1,If(VldMotiF15( _cMotivo, _lGeral ),_oDlgAud:End(),_nOpc := 0)},;
                                                               {||If(VldMotiF15( _cMotivo, _lGeral ),If(_lGeral,_oDlgAud:End(),_nOpc := 0),_nOpc := 0)},,_aButtons)

Return _lRet

Static Function GetUsrRetName(cUsr)
Return UsrRetName(cUsr)

Static Function GetUsrFullName(cUsr)
Return UsrFullName(cUsr)

//Montar campos no browse
Static Function AddColBrw(_oLbx,_nPos, _aCab,_aItem, _aPict,_aTam,_oAzul,_oVerde,_oVermelho,_oCinza,_oAmarelo)
/*
    If _nPos == 1
        _oLbx:AddColumn(TCColumn():New(_aCab[01], {|| If(_aItem[_oLbx:nAt,02]=="PC", _oAzul  ,;
                                                      If(_aItem[_oLbx:nAt,02]=="SC", _oVerde ,;
                                                      If(_aItem[_oLbx:nAt,02]=="CT", _oAmarelo ,;
                                                      If(_aItem[_oLbx:nAt,02]=="AE", _oVermelho ,;
                                                         _oCinza)))) } ,;
                                                      ,,,"LEFT", 010,.T.,.F.,,{|| .F. },,.F., ) )

    Else*/
        _oLbx:AddColumn(TCColumn():New(_aCab[_nPos], {|| _aItem[_oLbx:nAt,_nPos]}    ,_aPict[_nPos] ,,,"LEFT", _aTam[_nPos] ,.F.,.F.,,{|| .F. },,.F., ) )
//    Endif

Return Nil

//Mostrar dados do motivo
Static Function VMotAudit(_oLbx,_aItem)

    Local _cTexto1
    Local _cTexto2
    Local _oTMultiget1
    Local _oTMultiget2
    Local nPosA        := At("ANTES", Upper(_aItem[_oLbx:nAt,5]))-1
    Local nPosD        := At("DEPOIS", Upper(_aItem[_oLbx:nAt,5]))-1

    DEFINE DIALOG _oDlgAjst TITLE "Ajuste / Motivo" FROM 180, 180 TO 550, 700 PIXEL
    _cTexto1 := "Ajuste:" + CRLF
    _cTexto1 += Substr(Upper(_aItem[_oLbx:nAt, 5]), 1, nPosA) + CRLF + CRLF                     //Alteração Realizada
    _cTexto1 += LTrim(SubStr(Upper(_aItem[_oLbx:nAt, 5]), nPosA, nPosD - nPosA)) + CRLF + CRLF  //Valor contido Antes
    _cTexto1 += LTrim(Substr(Upper(_aItem[_oLbx:nAt, 5]), nPosD))                               //Valor contido Depois
    _cTexto2 := "Motivo:" + CRLF
    _cTexto2 += Upper(_aItem[_oLbx:nAt,6])

    _oTMultiget1 := tMultiget():new( 01, 01, {| x | if( pCount() > 0, _cTexto1 := x, _cTexto1 ) }, ;
                                    _oDlgAjst, 260, 92, , , , , , .T. )
    _oTMultiget2 := tMultiget():create( _oDlgAjst, {| x | if( pCount() > 0, _cTexto2 := x, _cTexto2 ) }, 92, 01, ;
                    260, 92, , , , , , .T. )

  ACTIVATE DIALOG _oDlgAjst CENTERED

Return .T.

//Retornar a pict para o campo no SX3 algumas não estão preenchidas sendo necessário este retorno
Static Function PictMotF15(_cCampo, xValor)

Local _cPict := X3PICTURE(_cCampo)
    //Caso localizou a pict não sera necessario validar
    If _cPict <> Nil .and. !EmPty(_cPict)
         Return _cPict
    Endif

    //Caso não Localizou será necessário  informar verificando o tipo
    If ValType("xValor") == "N"
        _cPict  := "@E "+Replicate("9",Len(xValor))
    ElseIf ValType("xValor") == "D"
        _cPict  := "@D"
    Else
        _cPict  := "@!"
    Endif

 Return _cPict

//Retornar o Tamanho
Static Function TamMoTF15(_aGrava,_nPos,_nCol)

Local _nTam := 10

    If Len(_aGrava[_nPos]) > 2 .and. ValType(_aGrava[_nPos,3]) == "N" //Caso seja maior que 2 é que possui tamanho predefinido
        _nTam  := _aGrava[_nPos,3]
        Return _nTam
    Endif

    _nTam := TamSX3(_aGrava[_nPos,_nCol])[1]
    If _nTam == Nil .or. _nTam <= 0
        _nTam := 10
    Endif

Return _nTam

//=====================================
Static Function VldMotiF15( _cMotivo, _lGeral )

Local _lRet := .T.
    If _lGeral  //quando for para mostrar tudo não validar motivo
        Return _lRet
    Endif
    If Empty(_cMotivo)
        //Conforme reunião 18/03/2020 Aide informou que não é necessário estar obrigatório DAC 19/03/2020
        //alinhado com Evandro que fique obrigatório 24/08/2020 não entre nesta opção quando for inclusão
        _lRet := .F.
        MsgAlert("Necessário informar o Motivo da Alteração")
    Endif

 Return _lRet

//Retornar um array com informação do campo no banco e da variavel relativa ao campo para que possa processar e validar as informações neste
Static Function carregaF15(_cTipo)

    Local _aRet     := {}
    Local _aRetVal  := {}
    Local _nPos
    Local aInfoCampo:= {}

    //Solicitações de Compras
    If _cTipo == "SC"
        DbSelectarea("SC1")
        Aadd(_aRet,{"C1_DRPIMP"     ,"cDRP"})
        Aadd(_aRet,{"C1_SOLICIT"    ,"cSolic"})
        Aadd(_aRet,{"C1_EMISSAO"    ,"dA110Data"})
        Aadd(_aRet,{"C1_UNIDREQ"    ,"cUnidReq"})
        Aadd(_aRet,{"C1_CODCOMP"    ,"cCodCompr"})
        Aadd(_aRet,{"C1_DRPIM"      ,"cFilEnt"})
        Aadd(_aRet,{"C1_NATUREZ"    ,"cCodNatu"})
        Aadd(_aRet,{"C1_XTIPOSC"    ,"cTpSC"})
        Aadd(_aRet,{"C1_CC"         ,"cCCusto"})
        Aadd(_aRet,{"C1_XNUMCT"     ,"cNumCt" })
        Aadd(_aRet,{"C1_XNUMREV"    ,"cNumRev"})
        Aadd(_aRet,{"C1_XSOL"       ,"cReqSol"})
        Aadd(_aRet,{"C1_FILENT"     ,"cFilEnt"})
        Aadd(_aRet,{"C1_TPOP"       ,"cTpOp"})
        Aadd(_aRet,{"C1_XTPIMP"     ,"cC1_XTPIMP"})
        Aadd(_aRet,{"C1_NR_PRO"     ,"cC1_NR_PRO"})
        Aadd(_aRet,{"C1_MOEDA"      ,"cC1_MOEDA"})
        Aadd(_aRet,{"C1_XTPREQ"     ,"cC1_XTPREQ"})
        Aadd(_aRet,{"C1_XREQUIS"    ,"cC1_XREQUIS"})
        Aadd(_aRet,{"C1_XREQFON"    ,"cC1_XREQFON"})
        Aadd(_aRet,{"C1_XREQMAI"    ,"cC1_XREQMAI"})
        Aadd(_aRet,{"C1_XOBSREQ"    ,"cC1_XOBREQ"})
        Aadd(_aRet,{"C1_XOBSITE"    ,"cC1_XOBITE"})

    //Contrato de Parceria
    ElseIf _cTipo $ "CP"
        DbSelectarea("SC3")
        AAdd(_aRet  ,{ "C3_EMISSAO", "dA125Emis"  })
        AAdd(_aRet  ,{ "C3_FORNECE", "cA125Forn"  })
        AAdd(_aRet  ,{ "C3_LOJA"   , "cA125Loj"   })
        AAdd(_aRet  ,{ "C3_COND"   , "cCondicao"  })
        AAdd(_aRet  ,{ "E4_DESCRI" , "cDescCond"  })
        AAdd(_aRet  ,{ "C3_CONTATO", "cContato"   })
        AAdd(_aRet  ,{ "C3_FILENT" , "cFilialEnt" })
        AAdd(_aRet  ,{ "C3_MSG"    , "cMsg"       })
        AAdd(_aRet  ,{ "C3_REAJUST", "cReajuste"  })
        AAdd(_aRet  ,{ "C3_TPFRETE", "cTpFrete"   })
        AAdd(_aRet  ,{ "C3_MOEDA"  , "nMoeda"     })
        AAdd(_aRet  ,{ "C3_TXMOEDA", "nTxMoeda"   })
        Aadd(_aRet  ,{ "C3_XOBSREQ", "cC3_SCOP"   })

    //Pedido de Compras
    ElseIf _cTipo $ "PC|AE"
        DbSelectarea("SC7")
        //Cabeçalho
        AAdd(_aRet, {"C7_EMISSAO",  "dA120Emis"})   //Data de Emissão
        AAdd(_aRet, {"C7_FORNECE",  "cA120Forn"})   //Fornecedor
        AAdd(_aRet, {"C7_LOJA",     "cA120Loj"})    //Loja
        AAdd(_aRet, {"C7_COND",     "cCondicao"})   //Condição de Pagamento
        AAdd(_aRet, {"E4_DESCRI",   "cDescCond"})   //Descrição da Condição de Pagamento
        AAdd(_aRet, {"C7_CONTATO",  "cContato" })   //Contato
        AAdd(_aRet, {"C7_FILENT",   "cFilialEnt"})  //Filial de Entrada
        AAdd(_aRet, {"C7_MOEDA",    "nMoedaPed" })  //Moeda
        AAdd(_aRet, {"C7_TXMOEDA",  "nTxMoeda"  })  //Taxa da Moeda
        AAdd(_aRet, {"C7_XTPPED",   "cC7_XTPREQ"})  //Tipo Pedido
        AAdd(_aRet, {"C7_XPRCNET",  "cC7_XPRCNET"}) //Preço Net
        AAdd(_aRet, {"C7_ENDENT",   "cC7_ENDENT"})  //Endereço de Entrega
        AAdd(_aRet, {"C7_COMPENT",  "cC7_COMPENT"}) //Complemento do Endereço de Entrega
        AAdd(_aRet, {"C7_BAIRENT",  "cC7_BAIRENT"}) //Bairro de Entrega
        AAdd(_aRet, {"C7_ESTENT",   "cC7_ESTENT"})  //Estado de Entrega
        AAdd(_aRet, {"C7_CEPENT",   "cC7_CEPENT"})  //CEP de Entrega
        AAdd(_aRet, {"C7_CODMUN",   "cC7_CODMUN"})  //Código do Município de Entrega
        AAdd(_aRet, {"C7_XSOL",     "cC7_XCODREQ"}) //Código do Requisitante
        AAdd(_aRet, {"C7_XREQUIS",  "cC7_XREQUIS"}) //Nome do Requisitante
        AAdd(_aRet, {"C7_XREQFON",  "cC7_XREQFON"}) //Telefone do Requisitante
        AAdd(_aRet, {"C7_INCOTER",  "cC7_INCOTER"}) //Incoterm
        AAdd(_aRet, {"C7_XOBSINC",  "cC7_XOBSINC"}) //Obs. Incoterm
        AAdd(_aRet, {"C7_XFORMAI",  "cC7_XFORMAI"}) //E-mails do Fornecedor
        AAdd(_aRet, {"C7_XREQMAI",  "cC7_XREQMAI"}) //E-mails da Solicitação
        AAdd(_aRet, {"C7_XREQMAI",  "cC7_XOBREQ"})  //Observação Geral da SC
        AAdd(_aRet, {"C7_XOBSCOT",  "cC7_XOBCOT"})  //Observação Geral da Cotação
        AAdd(_aRet, {"C7_XOBSCOM",  "cC7_SCOM"})    //Observação do Pedido
        AAdd(_aRet, {"C7_XOBSFOR",  "cC7_SFOR"})    //Observação para o Fornecedor
        AAdd(_aRet, {"C7_XOBSTST",  "cC7_XOCOM" })  //observação Compras

        //Rodapé
        //Aba 3 - Frete/Despesas
        AAdd(_aRet, {"C7_TPFRETE",  "cTpFrete"})    //Tipo do Frete
        AAdd(_aRet, {"C7_XFCA",     "cC7_XFCA"})    //Frete
        AAdd(_aRet, {"C7_FRETE",    "aValores[3]"}) //Frete
        AAdd(_aRet, {"C7_FRETCON",  "nFreteCon"})   //Valor do Frete Contratado
        AAdd(_aRet, {"C7_DESPESA",  "aValores[4]"}) //Despesa
        AAdd(_aRet, {"C7_SEGURO",   "aValores[7]"}) //Seguro
        AAdd(_aRet, {"C7_TRANSP",   "cTransp"})     //Código da Transportadora
        AAdd(_aRet, {"C7_TRANSLJ",  "cTransLj"})    //Loja da Transportadora

        //Aba 4 - Descontos
        AAdd(_aRet, {"C7_DESC1",    "nDesc1"})      //Desconto 1
        AAdd(_aRet, {"C7_DESC2",    "nDesc2"})      //Desconto 2
        AAdd(_aRet, {"C7_DESC3",    "nDesc3"})      //Desconto 3
        AAdd(_aRet, {"C7_VLDESC",   "aValores[2]"}) //Desconto 3

        //Aba 6 - Mensagem/Reajuste
        AAdd(_aRet, {"C7_MSG",      "cMsg"})        //Mensagem
        AAdd(_aRet, {"C7_REAJUST",  "cReajuste"})   //Reajuste

        //Origem Não identificada
        AAdd(_aRet, {"C7_PROVENT",  "cA120ProvEnt"})//Proventos
        AAdd(_aRet, {"C7_NATUREZ",  "cCodNatu"})    //Natureza
        AAdd(_aRet, {"C7_TPOP",     "cTpOP"})       //Tipo de Operação
    Endif
    //Reponsável por verificar se existe o campo
    _aRetVal := {}
    For _nPos := 1 To Len(_aRet)
        _cVar := _aRet[_nPos,2]
        If Type( _cVar ) == "U" .Or. Type(_aRet[_nPos][1]) == "U" .Or. FieldPos(_aRet[_nPos][1]) == 0
            Loop
        Else
            //Id 916 - Quando campo caractere apenas obtém a quantidade contida no tamanho SX3
            //Exemplo: C7_TPFRETE tem 1 posição no BD (C), porém em tela tem 4 (C-CIF) e por isso sempre gera divergência
            If (aInfoCampo := TamSX3(_aRet[_nPos][1]))[3] == "C"
                Aadd(_aRetVal, {_aRet[_nPos][1], Left(&_cVar, aInfoCampo[1])})
            Else
                Aadd(_aRetVal,{ _aRet[_nPos,1],&_cVar  })
            EndIf
        Endif
    Next _nPos

Return _aRetVal

//-------------------------------------------------------------------
/*/{Protheus.doc} VisMotiF15
Selecionar dados na tabela SZH referente ao historico para visualizar na tela
@author DAC denilso.carvalho
@since 16/03/2020
@version 1.0
/*/
//-------------------------------------------------------------------
Static Function VisMotiF15( _cDoc, _cTipo, _lGeral )

Local _cAliasTab    := GetNextAlias()
    Local cQuery        := ""

	Local _aMens        := {}
	Local _cMens
	Local _cOper


    cQuery := " Select SZH.R_E_C_N_O_ NREGSZH "
    cQuery += " From "+ RetSqlName("SZH") + " SZH "
    cQuery += " Where SZH.ZH_FILIAL = '"+ xFilial("SZH") +"' "
    cQuery += " And SZH.ZH_ORIGEM = '"+ _cTipo +"' "
    cQuery += " And SZH.ZH_DOCTO = '"+ _cDoc +"' "
    cQuery += " And SZH.D_E_L_E_T_ = ' ' "

    /*If _cTipo == "CT"
        cQuery += " And SZH.ZH_DOCTO <> 'CNT_DTNIV' "
    EndIf*/

    cQuery += " Order By SZH.R_E_C_N_O_ "

    dbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), _cAliasTab, .T., .F. )

    If (_cAliasTab)->(EOF())
        if lIsBlind
            Conout("Não existe histórico para este documento")
        else
            Msgalert("Nao existe historico para este documento")
        endif
        Return Nil
    Endif

    While (_cAliasTab)->(!EOF())
        SZH->(DbGoto( (_cAliasTab)->NREGSZH))
        If SZH->ZH_OPER == "A"
            _cOper := "Alteração de campo"
        ElseIf SZH->ZH_OPER == "I"
            _cOper := "Inclusão"
        ElseIf SZH->ZH_OPER == "E"
            _cOper := "Exclusão"
        Else
            _cOper := SZH->ZH_OPER+" <--- Não definido verificar"
        Endif

        If SZH->ZH_ORIGEM=="CT"
            _cMens :=   _cOper+" "+AllTrim(FWX3Titulo(SZH->ZH_CAMPO)) +"("+AllTrim(SZH->ZH_CAMPO)+") "+" Antes : "  + AllTrim(SZH->ZH_INFOANT) +" Depois: "  + AllTrim(SZH->ZH_INFATUA)
        Else
            //Id 916 - Correção apresentação da inclusão
            If SZH->ZH_OPER == "I" .Or. SZH->ZH_OPER == "E"
                _cMens := _cOper
            Else
                _cMens :=   _cOper + " " + AllTrim(FwX3Titulo(SZH->ZH_CAMPO)) +" Antes : "  + AllTrim(SZH->ZH_INFOANT) +;
                    " Depois: "  + AllTrim(SZH->ZH_INFATUA)
            EndIf
        End

        AAdd( _aMens, { _cMens,         ;                   //SZH->ZH_AJUSTE anteriormente campo sera exluido
                        SZH->ZH_ITEM,   ;             //numero do item
                        SZH->ZH_NUMREG, ;           //Registro do item (_cAliasTab)->NREGSZH
                        SZH->ZH_OPER,   ;
                        SZH->ZH_CAMPO,  ;
                        SZH->ZH_INFOANT,;
                        SZH->ZH_INFATUA,;
                        SZH->ZH_REVISAO,;
                        SZH->ZH_MOTIVO, ;
                        SZH->ZH_CODUSU, ;
                        SZH->ZH_DATAI,  ;
                        SZH->ZH_HORAI   ;
                        })

        (_cAliasTab)->(DbSkip())
    Enddo
    U_ApvAudiF15( _aMens, _cDoc, _cTipo, _lGeral)

If Select(_cAliasTab) <> 0 ; (_cAliasTab)->(DbCloseArea()) ;     Ferase(_cAliasTab+GetDBExtension()) ; Endif

Return Nil

Static Function GetTab(_cTpDoc,_cDoc)
Local lRet := .T.

Default _cDoc := ""
DbSelectArea("SC7")
SC7->(DbSetOrder(1))
if !SC7->(DbSeek(xFilial("SC7") + _cDoc))
    lRet := .F.
endif

DbSelectArea("SC1")
SC1->(DbSetOrder(1))
if !SC1->(DbSeek(xFilial("SC1") + _cDoc))
    lRet := .F.
endif

DbSelectArea("SC3")
SC3->(DbSetOrder(1))
if !SC3->(DbSeek(xFilial("SC3") + _cDoc))
    lRet := .F.
endif

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} TelAudiF15
Gravar dados na tabela SZH referente ao historico
@author DAC denilso.carvalho
@since 05/03/2020
@version 1.0
/*/
//-------------------------------------------------------------------
User Function TelMotivo(_cMotivo)

Local _lRet            := .T.
Local _aItem        := {}
Local _aCab            := {}
//Local _aGrava         := {}
//Local _aItemNovo     := {}
Local _aButtons        := {}
//Local _aInfo
//Local _aPosObj

Local _aCoors
Local _oDlgMot
//Local _nPos
//Local _nPos2
Local _oFWLayer
//Local _oPanelUp
Local _oPanelDown

Local _aPict
Local _aTam
Local _oFontT12        := TFont():New("Tahoma",,-12,.T.,.T.)

Default _cMotivo := SZH->ZH_MOTIVO
Default _lGeral  := .F.

    // Trecho descontinuado BSO MigCli
    //SX3->(DbSetOrder(2))
    //Prepara array para visualização
    _aCab  := {}
    _aItem := {}
    _aPict := {}
    _aTam  := {}

    Aadd(_aCab ,"St")
    Aadd(_aPict,"")
    Aadd(_aTam ,2)

    //Gravo o motivo relacionado ao ultimo item
    //_cMotivo := _aItem[Len(_aItem),6]
    _cMotivo := ""
     _aCoors  := FwGetDialogSize( oMainWnd )
    _aCoors[1] += 100
    _aCoors[2] += 100
    _aCoors[3] -= 150
    _aCoors[4] -= 300
    //DEFINE MSDIALOG oDlg TITLE cTitulo FROM 000,000 TO 080,300 PIXEL
	Define MsDialog _oDlgMot Title "Historico de Alteracoes" From _aCoors[1], _aCoors[2] To _aCoors[3], _aCoors[4] Pixel STYLE DS_MODALFRAME

    _oFWLayer := FWLayer():New()
	_oFWLayer:Init( _oDlgMot, .F., .T. )
    // Painel Superior
    _oFWLayer:AddLine( 'UP', 80, .F. )
    _oFWLayer:AddCollumn( 'ALL', 100, .T., 'UP' )
    _oPanelDown := _oFWLayer:GetColPanel( 'ALL', 'UP' )

    //_cMotivo := Space(500)
    TSay():New( 005,030,{||OemToAnsi("Motivo do Procedimento ?")},_oPanelDown,,_oFontT12,.F.,.F.,.F.,.T.,CLR_BLACK)
    _oMotivo := tMultiget():create( _oPanelDown, {| u | if( pCount() > 0, _cMotivo := u, _cMotivo ) },;
                                                       15, 03, 450, 80, _oFontT12, , , , , .T. )

	_oDlgMot:lEscClose := .F.  //não permitir ESC
	ACTIVATE MSDIALOG _oDlgMot CENTERED ON INIT EnchoiceBar(_oDlgMot,{|| _nOpc := 1,If(VldMotiF15( _cMotivo, _lGeral ),_oDlgMot:End(),_nOpc := 0)},;
                                                               {||If(VldMotiF15( _cMotivo, _lGeral ),If(_lGeral,_oDlgMot:End(),_nOpc := 0),_nOpc := 0)},,_aButtons)

Return _lRet


/*/{Protheus.doc} F015TRILHA()
Prepara dados para a gravação da trilha no padrão já existente
@author totvs.bandeira
@since 19/03/2026
@version 1.0
@Obs   000680
/*/
User Function F015TRILHA(lAprovou,_Num,_Tipo)
	Local _cDoc       :=  Substr(CN9->CN9_NUMERO,7,9)
	Local _aMens      :=  {}
    Local _NumReg     :=  CN9->(RecNo())
    Local cCampoatu   :=  "CN9_SITUAC"
    Local _cMens      := ""
    Local _cVar1      := ""
    Local _cVar2      := CN9->CN9_SITUAC  //Conteudo Alterado
    Local cDescMov    := ""

	Private cRevisObj   := CN9->CN9_REVISA  //000818

    If FunName() == "MATA094"
    	_cVar1  := "09"  //Conteudo anterior
    Else
    	_cVar1  := Space(TAMSX3("CN9_SITUAC")[1])
    endIf
    _cMens      :=  "Alterações do campo "+ AllTrim(FWX3Titulo(cCampoatu)) +" ("+AllTrim(cCampoatu)+") "+"Antes : "  + _cVar1 +" "+"Depois: "  + _cVar2

	AAdd( _aMens,{   _cMens,;
		""                  ,;  //numero do item
	_NumReg            , ;  //Registro do item
	"A"                , ;  //Tipo de Operação
	cCampoatu          , ;  //Campo
	_cVar1             , ;  //Conteudo anterior
	_cVar2             , ;  //Conteudo Alterado
	RetTitle(cCampoatu)  ;  //Conteudo Titulo
	})

    IF _Tipo == "RV"
        cDescMov := "REVISAO "+SubStr(Alltrim(_Num),16,3)
    Else
        cDescMov := "CONTRATO"
    Endif

	U_ApvAudiF15(_aMens,_cDoc,"CT",/*_lGeral*/,cDescMov + Iif(lAprovou," Aprovado"," Rejeitado"),/*_lCtr*/)

RETURN Nil
