#Include 'Protheus.ch'

/*/{Protheus.doc} User Function SX5NOTA
    (Ponto de entrada para filtrar a serie da nota fiscal.)
    @type Function
    @author Evandro Mariano
    @since 09/03/2022
    @Obs    DAC-Denilso 16/08/2023  - GAP420  Alçada de emissao de nf no Protheu
            Implementado Serie para Nota Fiscal de Remessa GAP 
/*/
User Function SX5NOTA(param_name)
Local _cChave   := Paramixb[3] //Chave da Tabela na SX5
Local _lRet     := .F.
Local _cSerie01 := Alltrim(SuperGetmv("ZCD_FAT001",.F.,"")) //Serie HYU (Barueri)
Local _cSerie02 := Alltrim(SuperGetmv("ZCD_FAT002",.F.,"")) //Serie Che (Barueri)
Local _cSerie03 := Alltrim(SuperGetmv("ZCD_FAT003",.F.,"")) //Serie SBR (Barueri)
Local _cSerie04 := Alltrim(SuperGetmv("ZCD_FAT004",.F.,"")) //Serie Nota Normal (Anhanguera)
Local _cSerie06 := Alltrim(SuperGetmv("ZCD_FAT006",.F.,"")) //Serie Nota Normal (Raposo)
Local _cSerie08 := Alltrim(SuperGetmv("ZCD_FAT008",.F.,"")) //Serie Nota Normal (SCS)
Local _cSerie11 := Alltrim(SuperGetmv("ZCD_FAT011",.F.,"")) //Serie Nota Normal (Changan)

/*Cria??o do Parametro na filial MONTADORA com o conteudo 5 */
Local _cSerie10  := Alltrim(SuperGetmv("ZCD_FAT010",.F.,"5")) // NOTAS DE VENDAS MATRIZ MONTADORA
Local _cSer10S   := Alltrim(SuperGetmv("ZCD_FATS10",.F.,"8")) // NOTAS DE SERVICO MATRIZ MONTADORA
//DAC-Denilso 16/08/2023  - GAP420  Alçada de emissao de nf no Protheu
//Local _cSerieSSR := Alltrim(SuperGetmv("CAOA_NFR03",.F.,"5")) // NOTAS DE REMESSA MATRIZ MONTADORA
//Local _cSerieESR := Alltrim(SuperGetmv("CAOA_NFR04",.F.,"5")) // NOTAS DE REMESSA MATRIZ MONTADORA
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033003"))
Local _cFilFRocha  	:= AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))
Local _cFilPavao  	:= AllTrim(SuperGetMV("CMP_FIL303",,"2010033003"))
Local _cFilRaposo  	:= AllTrim(SuperGetMV("CMP_FIL401",,"2010044001"))

Local lServ := .F. 

//Criação de Parâmetro para Remessa de Veicuo 

/* Filtro da rotina onde o ponto de entra ira selecionar as series das notas */
Local _xcRotina := SuperGetmv("ZCD_FILSER",,"MATA410|MATA460|VEIA060|VEIXA011|ZFATF019|MATA461|ZFATF031_MVC")

//If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
If ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
    //If AllTrim(FWFilial()) == "2001" //Barueri CD
    If ( AllTrim(FWCodFil()) $ _cFilFRocha )
        If FunName() $ "ZPECF013" //Filtrar somente quando for o MeuFatura
            If VS1->VS1_XMARCA $ "HYU"
                If Alltrim(_cChave) == AllTrim(_cSerie01)
                    _lRet := .T.
                EndIf
            ElseIf VS1->VS1_XMARCA $ "CHE"
                If Alltrim(_cChave) == AllTrim(_cSerie02)
                    _lRet := .T.
                EndIf
            ElseIf VS1->VS1_XMARCA $ "SBR"
                If Alltrim(_cChave) == AllTrim(_cSerie03)
                    _lRet  := .T.
                EndIf
            ElseIf VS1->VS1_XMARCA $ "CGN"
                If Alltrim(_cChave) == AllTrim(_cSerie11)
                    _lRet  := .T.
                EndIf
            Endif
        Else
            _lRet  := .T.
        EndIf
    //ElseIf AllTrim(FWFilial()) == "2010" //Anhanguera
    //    If Alltrim(_cChave) == AllTrim(_cSerie04)
    //        _lRet := .T.
    //    EndIf
    //ElseIf AllTrim(FWFilial()) == "2020" //Raposo
    ElseIf ( AllTrim(FWCodFil()) $ _cFilRaposo )
        If Alltrim(_cChave) == AllTrim(_cSerie06)
            _lRet := .T.
        EndIf
    //ElseIf AllTrim(FWFilial()) == "2030" //S?o Caetano do Sul
    //    If Alltrim(_cChave) == AllTrim(_cSerie08)
    //        _lRet := .T.
    //    EndIf
    Else
        _lRet := .T.
    EndIf
/* Luiz Ferreira - Consist em analisar filial,empresa e rotinas para apresentar apenas  serie 5 de faturamento */
//Elseif ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FWFilial()) == "2001" .And. AllTrim( FunName() ) $ _xcRotina ) //MATRIZ MONTADORA
ElseIf ( AllTrim(FWCodFil()) $ _cGrpMot ) //FRANCO DA ROCHA GAP474
    SC6->(dbSetOrder(1))
    SC6->(DbSeek( xFilial("SC6") + SC5->C5_NUM ))
    While SC6->(!Eof()) .And. SC6->C6_FILIAL == xFilial('SC6') ;
                        .And. SC6->C6_NUM == SC5->C5_NUM  
        If !Empty(SC6->C6_CODISS) 
            lServ := .T.
        EndIf
       SC6->(dbSkip())
    Enddo
    
    If Alltrim(_cChave) $ AllTrim(_cSerie10) .And. !lServ
        _lRet := .T. 
    ElseIf Alltrim(_cChave) $ _cSer10S  .And.  lServ
        _lRet := .T.
    EndIf
//ENVIO DE rEMESSA    
/*
Elseif ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FWFilial()) == "2001" .And. ;
        FWIsInCallStack("U_ZFT031NR")  ) ////MATRIZ MONTADORA REMESSA DE VEICULOS saida
    SC6->(dbSetOrder(1))
    SC6->(DbSeek( xFilial("SC6") + SC5->C5_NUM ))
    While SC6->(!Eof()) .And. SC6->C6_FILIAL == xFilial('SC6') ;
                        .And. SC6->C6_NUM == SC5->C5_NUM  
        If !Empty(SC6->C6_CODISS) 
            lServ := .T.
        EndIf
       SC6->(dbSkip())
    EndDo
    
    If Alltrim(_cChave) $ AllTrim(_cSerieSSR) .And. !lServ
        _lRet := .T. 
    ElseIf Alltrim(_cChave) $ _cSer10S  .And.  lServ
        _lRet := .T.
    EndIf
 */   
/*
Elseif ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FWFilial()) == "2001" .And. ;
        FWIsInCallStack("U_ZFT031RNF")  ) ////MATRIZ MONTADORA REMESSA DE VEICULOS ENTRADA
    If Alltrim(_cChave) $ AllTrim(_cSerieESR) 
        _lRet := .T. 
    ElseIf Alltrim(_cChave) $ _cSer10S  .And.  lServ
        _lRet := .T.
    EndIf
*/    
Else
    _lRet := .T. 
EndIf
 
Return(_lRet)
