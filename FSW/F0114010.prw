#Include "TOTVS.CH"
#include "COLORS.CH"

#Define cSEPARA ";"

/*/{Protheus.doc} F0114010          
            Ajustes de Saldos de Poder de Terceiros            
            Importação de Notas de Entrada via XML e Ajuste de Saldo SB6 via CSV
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      
@return
@history
/*/
User Function F0114010()
    Local aButtons          as array
    Local aSays             as array
    Local aParParamBox      as array
    Local aArqXML           as array
    Local cTESEnt           as character  
    Local cMsgRet           as character
    Local cRealName         as character
    Local cMsgStSX6         as character 
    Local cMask             as character
    Local cFile             as character
    Local cProcXML          as character   
    Local cLogsXML          as character
    Local nOpca             as numeric
    Local nTipo             as numeric
    Local nUltRg            as numeric  
    Local lExecOK           as logical
    Local oFont             as object
    Local oDlgFim           as object

    Private cSussXML        as character
    Private cFalhXML        as character
    Private aRetParamBox    as array    //Deve ser Private
    
    
    aRetParamBox            := {}       //Deve ser Private
    aButtons                := {}
    aSays                   := {}
    aArqXML                 := {}
    nOpca                   := 1    
    cCadastro               := "F0114010"
    cMsgRet                 := ""
    cRealName               := ""
    cMask                   := "Arquivos Texto" + "(*.TXT)|*.txt|"
    cFile                   := ""
       
    //Inclusão de informações para tela de processamento

    lExecOK := VerStSX6( @cMsgStSX6 )

    aAdd( aSays  ," Este programa realiza a atualização de Saldo de Poder Terceiro "                ) 
    aAdd( aSays  ,"  "                                                                              )
    aAdd( aSays  ,cMsgStSX6                                                                         )
    aAdd( aSays  ,"  "                                                                              )
    aAdd( aSays  ,'<b>' + " Sempre verifique os parâmetros antes da execução da rotina" + '</b>'    )
    aAdd( aSays  ," "                                                                               )
    aAdd( aSays  ," Confirma execução desta rotina?"                                                )

	aAdd( aButtons  ,{1 ,.T.    ,{ |o|  o:oWnd:End()     ;
                                 }                              ;
                     }                                          ;  
        )

    aAdd( aButtons  ,{5 ,.T.    ,{ |o|  ShowSX6()        ;
                                 }                              ;
                     }                                          ;  
        )

	aAdd( aButtons  ,{2 ,.T.    ,{ |o|  nOpca:= 0       ,;
                                        o:oWnd:End()	 ;
                                 }                              ;
                     }                                          ;
        )

    //Atualiza Variáveis de setup SX6
    if nOpca == 1 

        cTESEnt             := PadR( Alltrim( SuperGetMV( "FS_C011401" ,.f.    ,"" ) )  ,GetSX3Cache( "F4_CODIGO"   ,"X3_TAMANHO" ) )
        cProcXML            := Alltrim( SuperGetMV( "FS_C011402" ,.f.    ,"" )  )
        cSussXML            := Alltrim( SuperGetMV( "FS_C011403" ,.f.    ,"" )  )
        cFalhXML            := Alltrim( SuperGetMV( "FS_C011404" ,.f.    ,"" )  )
        cLogsXML            := Alltrim( SuperGetMV( "FS_C011405" ,.f.    ,"" )  )

    Endif

    //---
    Do While nOpca == 1  

        cMsgRet := ""       

        FormBatch( "Atualização de Saldo de Poder Terceiros"    ,aSays  ,aButtons )

        if nOpca == 1  .AND. lExecOK

            aParParamBox    := {}

            aAdd( aParParamBox 	,{  6                                                   ,;  // Tipo 6 -> File
                                    "Pasta Arquivos XML "                               ,;  // [2]-Descricao
                                    cProcXML                                            ,;  // [3]-String contendo o inicializador do campo
                                    ""                                                  ,;  // [4]-String contendo a Picture do campo
                                    ".T."                                               ,;  // [5]-String contendo a Valid
                                    ".T."                                               ,;  // [6]-String contendo a validacao When
                                    090                                                 ,;  // [7]-Tamanho do MsGet
                                    .F.                                                 ,;  // [8]-Flag .T./.F. Parametro Obrigatorio ?
                                    ""                                                  ,;  // [9]-Texto contendo os tipos de arquivo, exemplo: "Arquivos .CSV |*.CSV"
                                    ""                                                  ,;  // [10]-Diretorio inicial do cGetFile
                                    GETF_LOCALHARD + GETF_RETDIRECTORY                  ,;  // [11]-Número relativo a visualização, podendo ser por diretório ou por arquivo (0,1,2,4,8,16,32,64,128)
                                }                                                        ;
                )

            aAdd( aParParamBox 	,{  6                                                   ,;  // Tipo 6 -> File
                                    "Arquivo CSV de Ajuste "                            ,;  // [2]-Descricao
                                    ""                                                  ,;  // [3]-String contendo o inicializador do campo
                                    ""                                                  ,;  // [4]-String contendo a Picture do campo
                                    ".T."                                               ,;  // [5]-String contendo a Valid
                                    ".T."                                               ,;  // [6]-String contendo a validacao When
                                    090                                                 ,;  // [7]-Tamanho do MsGet
                                    .F.                                                 ,;  // [8]-Flag .T./.F. Parametro Obrigatorio ?
                                    "Arquivos .CSV |*.CSV"                              ,;  // [9]-Texto contendo os tipos de arquivo, exemplo: "Arquivos .CSV |*.CSV"
                                    ""                                                  ,;  // [10]-Diretorio inicial do cGetFile
                                    GETF_LOCALHARD                                      ,;  // [11]-Número relativo a visualização, podendo ser por diretório ou por arquivo (0,1,2,4,8,16,32,64,128)
                                }                                                        ;
                )

            if ParamBox(	aParParamBox						                        ,;  //01 - < aParametros > - Vetor com as configurações
                            "Preparação do Processamento"		                        ,;  //02 - < cTitle >      - Título da janela
                            aRetParamBox						                        ,;  //03 - < aRet >        - Vetor passador por referencia que contém o retorno dos parâmetros
                            {||VldParamB(cTESEnt    ,@aArqXML   ,@nTipo ,@nUltRg ) }    ,;  //04 - < bOk >         - Code block para validar o botão Ok
                                                                                        ,;  //05 - < aButtons >    - Vetor com mais botões além dos botões de Ok e Cancel
                            .t.									                        ,;  //06 - < lCentered >   - Centralizar a janela
                                                                                        ,;  //07 - < nPosX >       - Se não centralizar janela coordenada X para início
                                                                                        ,;  //08 - < nPosY >       - Se não centralizar janela coordenada Y para início
                                                                                        ,;  //09 - < oDlgWizard >  - Utiliza o objeto da janela ativa
                                                                                        ,;  //10 - < cLoad >       - Nome do perfil se caso for carregar
                            .f.									                        ,;  //11 - < lCanSave >    - Salvar os dados informados nos parâmetros por perfil
                            .f.	 								                         ;  //12 - < lUserSave >   - Configuração por usuário
                        )

                FWMsgRun(	NIL								            ,; 
                            {|oSay| fExecuta(   oSay            ,;
                                                nTipo           ,;
                                                aRetParamBox[1] ,;
                                                aArqXML         ,;
                                                aRetParamBox[2] ,;
                                                cTESEnt         ,;
                                                nUltRg          ,;
                                                @cMsgRet         ;
                                            )                    ;
                            }	                                        ,;
                            "Aguarde!"						            ,; 
                            "Processando dados"		                     ;
                        ) 

                //Gravação do LOG na pasta informada no parâmetro SX6
                cFile   := cLogsXML + DtoS( date() ) + "_" + StrTran( time()    ,":"    ,"" ) + "_F0114010_ Saldo de Poder em Terceiro.txt"
                MemoWrite( cFile, cMsgRet )

                cFile   := ""
                //--------------
                
                Define Font oFont Name "Mono AS" Size 5, 12

                Define MsDialog oDlgFim Title "Atualização concluida." From 3, 0 to 440, 620 Pixel

                @ 5, 5 Get oMemo Var cMsgRet Memo Size 300, 190 Of oDlgFim Pixel
                oMemo:bRClicked := { || AllwaysTrue() }
                oMemo:oFont     := oFont

                Define SButton From 200, 175 Type  2 Action oDlgFim:End() Enable Of oDlgFim Pixel 
                Define SButton From 200, 145 Type 13 Action ( cFile := cGetFile( cMask, "" ), If( cFile == "", .T., ;
                MemoWrite( cFile, cMsgRet ) ) ) Enable Of oDlgFim Pixel

                Activate MsDialog oDlgFim Center
                    
            Endif

        Endif

    Enddo

Return(Nil)
/*/{Protheus.doc} VerStSX6          
            Ajustes de Saldos de Poder de Terceiros            
            Verifica Status dos Parâmetros na SX6 e so permite execução quando existentes
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      cMsgStSX6   ,character  ,mensagem de execução da rotina [Referência @]
@return     lRet        ,logical    ,.T. Parâmetros cadastrados
                                     .F. Falha na verificação dos parâmetros
@history
/*/
Static Function VerStSX6(   cMsgStSX6   as character )
    Local lRet     as logical
    
    lRet           := .T.

    if  (   GetMV( "FS_C011401"  ,.T. ) .AND.   ;
            GetMV( "FS_C011402"  ,.T. ) .AND.   ;
            GetMV( "FS_C011403"  ,.T. ) .AND.   ; 
            GetMV( "FS_C011404"  ,.T. ) .AND.   ;
            GetMV( "FS_C011405"  ,.T. )         ;
        )
    
        if Empty( GetMV( "FS_C011401"  ,.F. ) ) .or. ;
           Empty( GetMV( "FS_C011402"  ,.F. ) ) .or. ;
           Empty( GetMV( "FS_C011403"  ,.F. ) ) .or. ;
           Empty( GetMV( "FS_C011404"  ,.F. ) ) .or. ;
           Empty( GetMV( "FS_C011405"  ,.F. ) ) 
        
            lRet        := .F.
            cMsgStSX6   := '<span style="font-size: 13px; color: red;"><b>Verificação SX6 = FALHA [Rotina não pode ser executada]<b></span>'

        Else

            cMsgStSX6   := '<span style="font-size: 13px; color: green;"><b>Verificação SX6 = SUCESSO [Rotina apta para execução]</b></span>'

        Endif

    Else

        lRet        := .F.
        cMsgStSX6   := '<span style="font-size: 13px; color: red;"><b>Verificação SX6 = FALHA [Rotina não pode ser executada]<b></span>'
    
    Endif

Return(lRet)
/*/{Protheus.doc} VerStSX6          
            Ajustes de Saldos de Poder de Terceiros            
            Exibe tela com status/conteúdo dos parâmetros envolvidos na rotina
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      
@return     
@history
/*/
Static Function ShowSX6()
    Local aSize         as array     
    Local cTitMnt       as character
    Local cFS011401A    as character
    Local cFS011402A    as character
    Local cFS011403A    as character
    Local cFS011404A    as character
    Local cFS011405A    as character
    Local cFS011401B    as character
    Local cFS011402B    as character
    Local cFS011403B    as character
    Local cFS011404B    as character
    Local cFS011405B    as character
    Local cTxtVerm      as character
    Local cTxtVerd      as character
    Local cTxtFim       as character
    Local cNLocaliz     as character
    Local lFS011401     as logical
    Local lFS011402     as logical
    Local lFS011403     as logical
    Local lFS011404     as logical
    Local lFS011405     as logical
    Local oBtn          as object
    Local oDlgMnt       as object
    Local oFWLayer      as object        
    Local oPan1         as object
    Local oPan2         as object
    Local oPan3         as object
    Local oPan4         as object
    Local oPan5         as object
    Local oPan6         as object


    aSize               := MsAdvSize()
    cTitMnt             := "Status dos Parâmetros"
    cFS011401A          := "FS_C011401 - Determina a TES utilizada na geração da movimentação fiscal (MATA910)"
    cFS011402A          := "FS_C011402 - Pasta padrão de Origem dos arquivos XML"
    cFS011403A          := "FS_C011403 - Pasta onde devem ser movidos arquivos XMLs executados com sucesso"
    cFS011404A          := "FS_C011404 - Pasta onde devem ser movidos arquivos XMLs executados com falha"
    cFS011405A          := "FS_C011405 - Pasta onde devem ser gravados os arquivos de LOGs"
    lFS011401           := GetMV( "FS_C011401"  ,.T. )
    lFS011402           := GetMV( "FS_C011402"  ,.T. )
    lFS011403           := GetMV( "FS_C011403"  ,.T. )
    lFS011404           := GetMV( "FS_C011404"  ,.T. )
    lFS011405           := GetMV( "FS_C011405"  ,.T. )
    cTxtVerm            := '<span style="font-size: 13px; color: red;"><b>'
    cTxtVerd            := '<span style="font-size: 13px; color: green;"><b>'
    cTxtFim             :='</span></b>'
    cNLocaliz           := cTxtVerm+"PARÂMETRO NÃO LOCALIZADO"+cTxtFim

    if lFS011401
        cFS011401B      := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_C011401"  ,.F.   ,""  ) + cTxtFim
    Else       
        cFS011401B      := cNLocaliz
    Endif

    if lFS011402
        cFS011402B      := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_C011402"  ,.F.   ,""  ) + cTxtFim
    Else       
        cFS011402B      := cNLocaliz
    Endif

    if lFS011403
        cFS011403B      := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_C011403"  ,.F.   ,""  ) + cTxtFim
    Else       
        cFS011403B      := cNLocaliz
    Endif

     if lFS011404
        cFS011404B      := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_C011404"  ,.F.   ,""  ) + cTxtFim
    Else       
        cFS011404B      := cNLocaliz
    Endif

     if lFS011405
        cFS011405B      := "Conteúdo Atual: " + cTxtVerd + SuperGetMV("FS_C011405"  ,.F.   ,""  ) + cTxtFim
    Else       
        cFS011405B      := cNLocaliz
    Endif
          
    Define  MSDialog    oDlgMnt                                                                 ;
            Title       "Monitor de Parâmetros SX6 [Atualização de Saldo de Poder Terceiros]"   ;
            FROM        aSize[7], aSize[1] TO aSize[6]-0210, aSize[5]-1200                      ;       
            PIXEL

        oFwLayer 	    := FwLayer():New()
        oFwLayer:init(oDlgMnt,.F.)

        oFWLayer:addLine( "PAR01"   ,016	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR01"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,"<b>"  +   cFS011401A  +"</b>" ,100    ,.F.    ,.T.	,{||}	,"PAR01"	,	)

        oFWLayer:addLine( "PAR02"   ,017	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR02"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,"<b>"  +   cFS011402A  +"</b>" ,100    ,.F.    ,.T.	,{||}	,"PAR02"	,	)

        oFWLayer:addLine( "PAR03"   ,017	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR03"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,"<b>"  +   cFS011403A  +"</b>" ,100    ,.F.    ,.T.	,{||}	,"PAR03"	,	)

        oFWLayer:addLine( "PAR04"   ,017	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR04"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,"<b>"  +   cFS011404A  +"</b>" ,100    ,.F.    ,.T.	,{||}	,"PAR04"	,	)

        oFWLayer:addLine( "PAR05"   ,017	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR05"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,"<b>"  +   cFS011405A  +"</b>" ,100    ,.F.    ,.T.	,{||}	,"PAR05"	,	)

        oFWLayer:addLine( "PAR06"   ,016	    ,.F.    )
        oFWLayer:addCollumn( "COL1"	,100	    ,.T.	            ,"PAR06"       )
        oFWLayer:addWindow( "COL1"	,"LIN1"	    ,'<b>' + "Ações" + '</b>'       ,100    ,.F.    ,.T.	,{||}	,"PAR06"	,	)

        oPan1      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR01"	) 
        oPan2      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR02"	) 
        oPan3      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR03"	) 
        oPan4      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR04"	) 
        oPan5      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR05"	) 
        oPan6      := oFWLayer:getWinPanel("COL1"	    ,"LIN1"	    ,"PAR06"	) 

        oSay1	:= TSay():New(002, 010, {|| cFS011401B} ,oPan1  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .F., , )
        oSay1	:= TSay():New(002, 010, {|| cFS011402B} ,oPan2  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .F., , )
        oSay1	:= TSay():New(002, 010, {|| cFS011403B} ,oPan3  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .F., , )
        oSay1	:= TSay():New(002, 010, {|| cFS011404B} ,oPan4  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .F., , )
        oSay1	:= TSay():New(002, 010, {|| cFS011405B} ,oPan5  ,"" , ,  , , , .T.,      ,            , 300, 10, , , , , , .F., , )
        
        oBtn    := TButton():New( 001   ,200    ,"SAIR" ,oPan6  ,{|| oDlgMnt:End()} ,037    ,015,,,,.T.,,"",,,,.F. )

    Activate MSDialog oDlgMnt Centered

Return(.T.)
/*/{Protheus.doc} VldParamB          
            Ajustes de Saldos de Poder de Terceiros            
            Valida dados inseridos no parambox + TES
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      cTESEnt         ,character  ,TES que será usada no msExecAuto MatA910 
            aArqXML         ,array      ,Array com os dados dos arquivos XML
            nTipo           ,numeric    ,Tipo de execução [1-XML / 2-CSV / 3-Ambos]
            nUltRg          ,numeric    ,Quantidade de registros do CSV
@return     lRet            ,logical    ,.T. OK / .F. Falha
@history
/*/
Static Function VldParamB(  cTESEnt         as character    ,;
                            aArqXML         as array        ,;
                            nTipo           as numeric      ,;
                            nUltRg          as numeric       ;
                         )                             
    Local cTxtConf  as character
    Local cPastaXML as character
    Local cArqCSV   as character
    Local lRet      as logical
  

    lRet            := .T.
    cPastaXML       := Alltrim( aRetParamBox[1] )
    cArqCSV         := Alltrim( aRetParamBox[2] )

    //Valida TES
    SF4->( dbSetOrder(1) )
    if SF4->( msSeek( xFilial("SF4") + cTESEnt ) )

        If SF4->F4_CONTERC == "2"

            cTxtConf	:=  "TES informanda no Parâmentro FS_C011401-<b>" + Alltrim(cTESEnt) + "</b>, não controla poder de terceiro."          + CRLF +;
                            "Campo Amz. Terc.? [F4_CONTERC] = '2' "                                                                     + CRLF  + CRLF +;
                            "Confirma execução da Rotina?"  

            lRet	:= MsgYesNo(cTxtConf)			

        Endif

        If lRet .and. SF4->F4_PODER3 <> "R"

            cTxtConf	:=  "TES informanda no Parâmentro FS_C011401-<b>" + Alltrim(cTESEnt) + "</b>, não gera estoque [SB6] "                  + CRLF +;
                            "Campo Poder Terc. [F4_PODER3] <> 'R' "                                                                     + CRLF  + CRLF +;
                            "Confirma execução da Rotina?"  

            lRet	:= MsgYesNo(cTxtConf)

        Endif

    Else

       MsgStop("TES informanda no Parâmentro FS_C011401-<b>" + Alltrim(cTESEnt) + "</b>, não localizada no Protheus" + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
       lRet	:=  .f.

    endif

     //Valida Param 1 [pasta xml]
    if lRet .and. !Empty(cPastaXML)
       
        //Verificar arquivos existentes para importar	
        aArqXML	    := Directory( cPastaXML + "*.XML" )

        If Empty(aArqXML)

            MsgStop("Não foram localizados arquivos do tipo XML na pasta selecionada " + CRLF + cPastaXML + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")		
            lRet    := .f.

        EndIf

    Endif

    //Valida Param 2 [arquivo csv]        
    if lRet .and. !Empty(cArqCSV)
        
        If !File(cArqCSV)

            If cArqCSV <> ""
                MsgStop("O arquivo " + cArqCSV + " não foi encontrado." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")		
            EndIf

            lRet    := .f.

        Else

            //Quantidade de linhas no Arquivo
            If FT_FUse(cArqCSV) = -1

                MsgStop("Erro na abertura do arquivo :" + cArqCSV, "ATENÇÃO")
                lRet    := .f.

            Else

                FT_FGoTop()
                nUltRg := FT_FLastRec() - 1
                FT_FUse()

                //Abertura do arquivo de importacao
                If nUltRg <= 0 

                    MsgStop("O arquivo " + cArqCSV + " não tem o formato válido." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")
                    lRet    := .f.		

                Else

                    If nUltRg > 999999999 

                        MsgStop("Tamanho do Arquivo " + cArqCSV + " excede a capacidade permitida." + CRLF + CRLF + "O processo será abortado!", "ATENÇÃO")                        
                        lRet    := .f.

                    EndIf

                Endif

            Endif

        Endif
        //---
    
    Endif


    if lRet
        

        if Empty( aRetParamBox[1] ) .and. !Empty( aRetParamBox[2] ) 

            cTxtConf    :=  "Pasta de Processamento de Arquivos XMLs não informada! "       + CRLF + CRLF +;
                            "Confirma execução da rotina apenas para Ajustes do CSV?"

            nTipo       := 2
            lRet        := MsgYesNo(cTxtConf)

        Elseif Empty( aRetParamBox[2] ) .and. !Empty( aRetParamBox[1] )
        
            cTxtConf    :=  "Pasta de Processamento de Arquivos CSVs não informada! "       + CRLF + CRLF +;
                            "Confirma execução da rotina apenas para arquivos XMLs ?"

            nTipo       := 1
            lRet        := MsgYesNo(cTxtConf)

        Elseif Empty( aRetParamBox[2] ) .and. Empty( aRetParamBox[1] )

            cTxtConf    :=  "Nenhum dado informado!"                                        + CRLF + CRLF +;
                            "Processo abortado"

            lRet        := .f.
            msgAlert( cTxtConf )
            
        Else

            cTxtConf    :=  "Pasta de Arquivos XML e Arquivo CSV informados! "              + CRLF + CRLF +; 
                            "Confima execução da rotina para XML e CSV?"

            nTipo       := 3                                
            lRet        := MsgYesNo(cTxtConf)


        Endif
    
    Endif

Return( lRet )
/*/{Protheus.doc} fExecuta          
            Ajustes de Saldos de Poder de Terceiros            
            Realiza a execução dos processos solicitados pelo usuário
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      oSay            ,object     ,Objeto para exibição de mensagens em tela
            nTipo           ,numeric    ,Tipo de execução [1-XML / 2-CSV / 3-Ambos]
            cPastaXML       ,character  ,Pasta dos XMLs 
            aArqXML         ,array      ,Dados dos arquivos XMLs que serão executados
            cArqCSV         ,character  ,Arquivos CSV
            cTESEnt         ,character  ,TES que será utilizada no msExecAuto MatA910
            nUltRg          ,numeric    ,Qtd registro do CSV
            cMsgRet         ,character  ,Mensagem do processamento [Referência @]

@return     Nil
@history
/*/
Static Function fExecuta(   oSay            as object       ,;
                            nTipo           as numeric      ,;
                            cPastaXML       as character    ,;
                            aArqXML         as array        ,;
                            cArqCSV         as character    ,;
                            cTESEnt         as character    ,;
                            nUltRg          as numeric      ,;
                            cMsgRet         as character     ;
                        )
    Local aCabSF1       as array
    Local aIteSD1       as array
    Local aSM0          as array
    Local cGlbQtExec    as character
    Local cGlbQtFalh    as character
    Local cMsgExec      as character
    Local cGlbMsExec    as character
    Local cChvNF        as character
    Local cMsgAux       as character    
    Local cContExec     as character
    Local cStampIni     as character
    Local cTempoTot     as character
    Local cMsgCSV       as character
    Local nIniProc      as character
    Local nFimProc      as character
    Local cXMLSuc       as character
    Local cXMLFal       as character
    Local cExecTot      as character   
    Local cMsgTot       as character
    Local cCSVTot       as character
    Local cCSVSuc       as character
    Local cCSVFal       as character
    Local n_Xml         as numeric   
    Local cQtdExec      as numeric
    Local nPosDocSF1    as numeric
    Local nPosSerSF1    as numeric                                   
    Local nPosForSF1    as numeric     
    Local nPosLojSF1    as numeric 
    Local nTempoTot     as numeric
    Local nQtdHr        as numeric 
    Local nQtdSg        as numeric 
    Local nQtdDs        as numeric 
    Local nMaxThread    as numeric
    Local lCtrlExec     as logical
    Local lLib          as logical
    Local lLoadOK       as logical 

    lLib                := .F.
    cMsgExec            := ""
    cChvNF              := ""
    cMsgAux             := ""
    cMsgCSV             := ""
    cStampIni           := FWTimeStamp( 2 )
    nIniProc            := Val( FWTimeStamp(4) )
    cTempoTot           := ""
    cXMLSuc             := "00000"
    cXMLFal             := "00000"
    cExecTot            := "00000"
    cExecSuc            := "00000"
    cExecFal            := "00000"
    nQtdHr              := 0
    nQtdSg              := 0
    nQtdDs              := 0
    cMsgTot             := ""
    nMaxThread          := 5
    lCtrlExec           := .T.
    cCSVTot             := "00000"
    cCSVSuc             := "00000"
    cCSVFal             := "00000"
    aSM0                := {}

    //--------------
    cGlbQtExec          := "nQEx" + __cUserID
    //Atualiza a variável global
    PutGlbValue( cGlbQtExec   ,"0000" )

    cGlbQtFalh          := "nQFl" + __cUserID
    //Atualiza a variável global
    PutGlbValue( cGlbQtFalh   ,"0000" )
    //-------------

    SF1->( dbSetOrder(1) )  //F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO
    SA2->( dbSetOrder(3) )  

    aSM0 := FWLoadSM0()

    //Leitura do XMLs
    if nTipo == 1 .or. nTipo == 3

        For n_Xml   := 1 to Len( aArqXML )

            aCabSF1 := {}
            aIteSD1 := {}
            cMsgAux := ""

            cContExec        := Strzero( Val( GetGlbValue( cGlbQtExec ) )    ,5  ,0 )

            oSay:cCaption   := "XML Processados: " + Strzero(n_Xml  ,5  ,0) + "|msExecAuto em Andamento " + cContExec
            ProcessMessages()

            lLoadOk := LoadXML( aCabSF1                                                 ,;
                                aIteSD1                                                 ,;
                                Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] )       ,;
                                cTESEnt                                                 ,;
                                @cChvNF                                                 ,;
                                @cMsgRet                                                ,;
                                aSM0                                                     ;
                              )

            if lLoadOK 

                cXMLSuc     := Soma1( cXMLSuc )

                nPosDocSF1  := aScan( aCabSF1,{|x| Alltrim(x[1]) == "F1_DOC"         }  )
                nPosSerSF1  := aScan( aCabSF1,{|x| Alltrim(x[1]) == "F1_SERIE"       }  )      
                nPosForSF1  := aScan( aCabSF1,{|x| Alltrim(x[1]) == "F1_FORNECE"     }  )      
                nPosLojSF1  := aScan( aCabSF1,{|x| Alltrim(x[1]) == "F1_LOJA"        }  )                      

                If SF1->( msSeek(   FWxFilial("SF1")                                                                +;
                                    PadR( aCabSF1[nPosDocSF1,2]    ,GetSX3Cache( "F1_DOC"       ,"X3_TAMANHO" ) )   +;
                                    PadR( aCabSF1[nPosSerSF1,2]    ,GetSX3Cache( "F1_SERIE"     ,"X3_TAMANHO" ) )   +;
                                    PadR( aCabSF1[nPosForSF1,2]    ,GetSX3Cache( "F1_FORNECE"   ,"X3_TAMANHO" ) )   +;
                                    PadR( aCabSF1[nPosLojSF1,2]    ,GetSX3Cache( "F1_LOJA"      ,"X3_TAMANHO" ) )    ;
                                )                                                                                    ;
                        )

                    cMsgAux         :=  "Falha no Processamento!"                           + CRLF          +;
                                        "Filial: "      + cFilAnt               + "| "  +;
                                        "Documento: "   + aCabSF1[nPosDocSF1,2] + "| "  +;
                                        "Série: "       + aCabSF1[nPosSerSF1,2] + "| "  +;
                                        "Fornecedor: "  + aCabSF1[nPosForSF1,2] + "| "  +;
                                        "Loja: "        + aCabSF1[nPosLojSF1,2]             + CRLF          +;
                                        "Documento já existe na base Protheus"              + CRLF  + CRLF
                
                    cGlbMsExec      := "c" + __cUserID + Strzero( n_Xml  ,5  ,0 )
                    PutGlbValue( cGlbMsExec   ,cMsgAux                          )

                Else

                    lCtrlExec   := .T.

                    Do While lCtrlExec

                        //Variável Global [controle de Threads]
                        cQtdExec        := GetGlbValue( cGlbQtExec ) 

                        if Val( GetGlbValue( cGlbQtExec ) ) < nMaxThread

                            lCtrlExec   := .F.

                            cQtdExec        := Soma1( cQtdExec                          )    
                            PutGlbValue( cGlbQtExec   ,cQtdExec                         )

                            cGlbMsExec      := "c" + __cUserID + Strzero( n_Xml  ,5  ,0 )
                            PutGlbValue( cGlbMsExec   ,""                               )


                            cExecTot        := Soma1( cExecTot )                                                          
                            
                            //Execução do msExecAuto MatA910 via Starjob                
                            StartJob(   "U_F0114011"                    ,;
                                        GetEnvServer()                  ,; 
                                        .F.                             ,;                              
                                        aCabSF1                         ,;
                                        aIteSD1                         ,;
                                        cChvNF                          ,;
                                        cGlbQtExec                      ,;
                                        cGlbMsExec                      ,; 
                                        cGlbQtFalh                      ,;                          
                                        cEmpAnt                         ,;
                                        cFilAnt                         ,;
                                        Alltrim( aArqXML[n_Xml ,1] )     ;
                                    )       
                            
                        Else

                           Sleep(2000)          

                        Endif                    

                    Enddo

                    Sleep(500)  //Aguarda meio segundo antes da leitura do próximo XML

                Endif

            Else

                cXMLFal := Soma1( cXMLFal )
                //move para pasta falha erro no XML 
                lRet    := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )
             
            Endif

        Next

        //Aguarda execução dos ExecAutos em segundo plano antes de continuar    
        Do While !lLib   

            cQtdExec        := GetGlbValue( cGlbQtExec ) 
            cContExec       := Strzero( Val( GetGlbValue( cGlbQtExec ) )    ,5  ,0 )

            oSay:cCaption   := "Aguarde! Gerando Doc. Entrada | Restantes: " + cContExec
            ProcessMessages()

            if Val(cQtdExec) == 0
                lLib := .T.
                ClearGlbValue( cGlbQtExec )
                Exit
            Endif

            Sleep(1000)     //Aguarda 1 segundo antes da próxima verificação

        Enddo

        //Logs do MsExecAuto
        For n_Xml   := 1 to Len( aArqXML )

            cGlbMsExec  :=  "c" + __cUserID + Strzero( n_Xml  ,5  ,0 )
            
            if Empty( GetGlbValue( cGlbMsExec ) )

                //Não executou execauto mover para falha 
                lRet    := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )
               
            Else
                               
                cMsgExec    +=  "[F0114010 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo XML: " + Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] )    + CRLF          +;
                                "Log de Processamento "                                                                                                     + CRLF          +;
                                GetGlbValue( cGlbMsExec )                                                                                                   + CRLF 

                               
                if AT(  "FALHA" ,GetGlbValue( cGlbMsExec ) ) > 0

                    lRet    := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cFalhXML +  Alltrim( aArqXML[n_Xml ,1] ) )

                Else                 
                
                    lRet    := MoveXML( Alltrim(cPastaXML) + Alltrim( aArqXML[n_Xml ,1] ) ,cSussXML +  Alltrim( aArqXML[n_Xml ,1] ) )

                Endif

                cMsgExec    += "" + CRLF + CRLF

                //Exclui variável global
                ClearGlbValue( cGlbMsExec )             

            Endif
           
        Next

        if Empty(cMsgExec)

            cMsgExec    :=  "Não ocorreram gerações de Documentos de Entrada " + CRLF +;
                            "Verifique o Log gerado na Fase 1 " + CRLF 
        Endif  

        cExecFal    := Strzero( Val( GetGlbValue( cGlbQtFalh ) )    ,5  ,0 )
        cExecSuc    := Strzero( Val( cExecTot ) - Val( GetGlbValue( cGlbQtFalh ) )  ,5  ,0 )

        ClearGlbValue( cGlbQtFalh ) 

    Else

        cMsgRet     :=  "Não ocorreu leitura de pasta XML "  + CRLF +;  
                        "Pasta não selecionada pelo usuário "+ CRLF

        cMsgExec    := cMsgRet  

    Endif
    
    //Leitura do CSV
    if nTipo == 2 .or. nTipo == 3
    
        oSay:cCaption	:= "Processando CSVs " 
		ProcessMessages()

        ExecCSV( cArqCSV    ,nUltRg ,oSay   ,@cMsgCSV    ,@cCSVTot    ,@cCSVSuc    ,@cCSVFal )

    Else

        cMsgCSV :=  "Não ocorreram Ajustes de Saldos Poder Terceiros " + CRLF +;
                    "Arquivo CSV não selecionado pelo usuário " + CRLF

    Endif    

    nFimProc        := Val( FWTimeStamp(4)      )
    nTempoTot       := ( nFimProc - nIniProc    )

    if nTempoTot > 59

        nQtdHr  := nTempoTot / 60
        nQtdSg  := Mod( nTempoTot    ,60 )

        if nQtdHr > 24
        
            nQtdDs  := nQtdHr / 24
            nQtdHr  := Mod(nQtdHr    ,24)

            cTempoTot   :=  Strzero( nQtdDs    ,2  ,0 ) + " Dia(s), "                                               +;
                            iif( nQtdHr > 0 ,Strzero(  nQtdHr    ,2  ,0 )           + " Hora(s) "       ,""     )   +;
                            iif( nQtdSg > 0 ,"e " + Strzero(  nQtdSg    ,2  ,0 )    + " Segundo(s) "    ,""     )

        Else

            cTempoTot   :=  Strzero( nQtdHr    ,2  ,0 ) + " Hora(s) "                                               +;
                            iif( nQtdSg > 0 ,"e " + Strzero(  nQtdSg    ,2  ,0 ) + " Segundos "   ,"" )

        Endif
        
    Else
        cTempoTot   := Strzero( nTempoTot    ,2  ,0 ) + " Segundo(s)"
    Endif
   
    cMsgRet :=  "[FASE 1 - Leitura do XML] ----------------------------"                + CRLF      + CRLF  +;
                iif( Empty( cMsgRet ) ,"" ,cMsgRet)                                                 + CRLF  +;
                "//----------------------------------------------------"                + CRLF      + CRLF  +;
                "[FASE 2 - Geração de Documentos de Entrada] ----------"                + CRLF      + CRLF  +;
                cMsgExec                                                                            + CRLF  +;                
                "//----------------------------------------------------"                + CRLF      + CRLF  +;
                "[FASE 3 - Leitura CSV | Ajuste de Saldo] -------------"                + CRLF      + CRLF  +;
                cMsgCSV                                                                             + CRLF  +;
                "//----------------------------------------------------"                + CRLF      + CRLF  +;
                "[Métricas] -------------------------------------------"                + CRLF      + CRLF  +;
                "Total XML Processados........: " + Strzero( Len( aArqXML ) ,5  ,0 )                + CRLF  +;
                "XML Sucesso..................: " + cXMLSuc                                         + CRLF  +;
                "XML Falha....................: " + cXMLFal                                         + CRLF  +;
                CRLF +;
                "Total msExecAuto Executados..: " + cExecTot                                        + CRLF  +;
                "Doc. Entrada Sucesso.........: " + cExecSuc                                        + CRLF  +;
                "Doc. Entrada Falha...........: " + cExecFal                                        + CRLF  +;
                CRLF +;
                "Total CSV Processados........: " + cCSVTot                                         + CRLF  +;  
                "CSV Sucesso..................: " + cCSVSuc                                         + CRLF  +;  
                "CSV Falha....................: " + cCSVFal                                         + CRLF  +;  
                CRLF +;
                "Inicio do Processamento......: " + cStampIni                                       + CRLF  +;
                "Final do Processamento.......: " + FWTimeStamp( 2 )                                + CRLF  +;
                "Tempo Total de Execução......: " + cTempoTot

Return( Nil )
/*/{Protheus.doc} LoadXML          
            Ajustes de Saldos de Poder de Terceiros            
            Realiza a execução dos processos solicitados pelo usuário
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      aCabSF1     ,array          ,Cabeçalho com dados da NF para o msExecAuto MatA910   (preenchido nesta função)
            aIteSD1     ,array          ,Itens com dados da NF para o msExecAuto MatA910       (preenchido nesta função)
            cArqXML     ,character      ,Nome do Arquivo XML
            cTESEnt     ,chararcter     ,TES que será utilizada no msExecAuto MatA910
            cChvNF      ,character      ,Chave da NF
            cMsgRet     ,character      ,Mensagem do processamento
@return     lRet        ,logical        ,.T.=Sucesso / .F.=Falha na leitura do XML
@history
/*/
Static Function LoadXML(    aCabSF1     as array        ,;
                            aIteSD1     as array        ,;
                            cArqXML     as character    ,;
                            cTESEnt     as chararcter   ,;
                            cChvNF      as character    ,;
                            cMsgRet     as character    ,;
                            aSM0        as array         ;
                        )
   
    Local cError        as character
    Local cWarning      as character
    Local cF1_DOC       as character
    Local cF1_SERIE     as character
    Local cSeqIt        as character
    Local cMsgAux       as character
    Local cCGCXML       as character
    Local cPrdXML       as character
    Local dF1_EMISSAO   as date
    Local nD1_QUANT     as numeric
    Local nD1_VUNIT     as numeric
    Local nD1_TOTAL     as numeric
    Local n_ItNf        as numeric
    Local lRet          as logical
    Local oXml          as object
        
    cError              := ""
    cWarning            := ""
    oXml                := Nil
    cF1_DOC             := ""
    cF1_SERIE           := ""
    dF1_EMISSAO         := Ctod("")
    cCGCXML             := ""
    cPrdXML             := ""
    nD1_QUANT           := 0
    nD1_VUNIT           := 0
    nD1_TOTAL           := 0
    n_ItNf              := 0
    cSeqIt              := "0000"
    cMsgAux             := ""
    lRet                := .T.
    lCabecOk            := .T.
    lItensOK            := .T.

    cMsgRet             +=  CRLF + "[F0114010 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo XML: " +  Alltrim( cArqXML ) + CRLF 
                       
    If File(cArqXML)
       
        // Cria o objeto XML a partir do arquivo
        oXml := XmlParser( MemoRead(cArqXML), "_", @cError, @cWarning )

        If oXml <> Nil                
            
            // 1. Dados do Cabeçalho (Ide)
            If ( oXml:_NFeProc:_NFe:_infNFe:_ide != Nil )
                cF1_DOC     := PadR( oXml:_NFeProc:_NFe:_infNFe:_ide:_nNF:Text      ,GetSX3Cache("F1_DOC"   ,"X3_TAMANHO") )
                cF1_SERIE   := PadR( oXml:_NFeProc:_NFe:_infNFe:_ide:_serie:Text    ,GetSX3Cache("F1_SERIE" ,"X3_TAMANHO") )
                dF1_EMISSAO := STOD(StrTran(Left(oXml:_NFeProc:_NFe:_infNFe:_ide:_dhEmi:Text, 10), "-", ""))
            Else

                cMsgRet     +=  "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_ide "            + CRLF  
                lCabecOk    := .F.

            EndIf

            // 2. Dados do Emitente (Emit)
            If ( oXml:_NFeProc:_NFe:_infNFe:_emit != Nil )

                cCGCXML     := PadR( oXml:_NFeProc:_NFe:_infNFe:_emit:_CNPJ:Text    ,GetSX3Cache( "A2_CGC"   ,"X3_TAMANHO") )                

		        If aScan( aSM0  ,{ |x| x[18] == AllTrim(cCGCXML) } ) > 0 

                    cMsgRet     +=  "CNPJ Localizado na SM0 - Nota Fiscal tipo Intercompany " + cCGCXML + CRLF 
                    lCabecOk    := .F.

                Else
                  
                    if SA2->( msSeek( xFilial("SA2") + cCGCXML ) )

                        cCodSA2 := SA2->A2_COD
                        cLojSA2 := SA2->A2_LOJA
                        cNomSA2 := SA2->A2_NOME                    

                    Else

                        cMsgRet     +=  "Fornecedor não localizado para o CNPJ: " + cCGCXML             + CRLF 
                        lCabecOk    := .F.

                    Endif

                Endif
                
            Else

                cMsgRet     +=  "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_emit "           + CRLF  
                lCabecOk    := .F.

            EndIf

            // 3. Chave da NF
            If ( oXml:_NFeProc:_protNFe:_InfProt:_CHNFE != Nil )

                cChvNF      := Alltrim( oXml:_NFeProc:_protNFe:_InfProt:_CHNFE:Text)
                               
            Else

                cMsgRet     +=  "Falha na leitura da TAG - oXml:_NFeProc:_protNFe:_InfProt:_CHNFE "    + CRLF  
                lCabecOk    := .F.

            EndIf

            if lCabecOk       
            
                // 3. Dados dos Itens (det) - Exemplo pegando o primeiro item [1]   
                If ( oXml:_NFeProc:_NFe:_infNFe:_det != Nil )

                    if Valtype(oXml:_NFeProc:_NFe:_infNFe:_det) == "A"

                        nQtdItNF    := Len(oXml:_NFeProc:_NFe:_infNFe:_det)                        

                    Else

                        nQtdItNF    := 1

                    Endif

                    SB1->( dbSetOrder( 1) ) //B1_FILIAL+B1_COD
                    SA5->( dbSetOrder(14) ) //A5_FILIAL+A5_FORNECE+A5_LOJA+A5_CODPRF

                    For n_ItNf := 1 To nQtdItNF

                        if nQtdItNF == 1
                            oItem   := oXml:_NFeProc:_NFe:_infNFe:_det:_prod                        
                        Else
                            oItem   := oXml:_NFeProc:_NFe:_infNFe:_det[n_ItNf]:_prod                        
                        Endif

                        cPrdXML     := PadR( oItem:_cProd:Text    ,GetSX3Cache( "A5_CODPRF " ,"X3_TAMANHO" ) )

                        //Localiza Códido do Produto da NF no Protheus 
                        
                        if SA5->( msSeek( xFilial("SA5") + cCodSA2 + cLojSA2 + cPrdXML) )

                            cCodSB1	    := PadR( SA5->A5_PRODUTO    ,GetSX3Cache( "B1_COD"  ,"X3_TAMANHO" ) )
                            //---------  

                            If SB1->( msSeek( FWxFilial("SB1") + cCodSB1 ) )  

                                if SB1->B1_MSBLQL <> "1"

                                    aLinha      := {}
                                    cSeqIt      := Soma1( cSeqIt )

                                    nD1_QUANT   := Val(oItem:_qCom:Text       )
                                    nD1_VUNIT   := Val(oItem:_vUnCom:Text     )
                                    nD1_TOTAL   := nD1_QUANT * nD1_VUNIT

                                    aAdd(aLinha ,{ "D1_TES"      ,cTESEnt       ,Nil } )
                                    aAdd(aLinha ,{ "D1_ITEM"     ,cSeqIt        ,Nil } ) 
                                    aAdd(aLinha ,{ "D1_COD"      ,cCodSB1       ,Nil } )
                                    aAdd(aLinha ,{ "D1_QUANT"    ,nD1_QUANT     ,Nil } )
                                    aAdd(aLinha ,{ "D1_VUNIT"    ,nD1_VUNIT     ,Nil } )
                                    aAdd(aLinha ,{ "D1_TOTAL"    ,nD1_TOTAL     ,Nil } )

                                    aAdd( aIteSD1   ,aLinha ) 

                                    cMsgAux     +=  "Item: "                + cSeqIt                                                            + "|"               +;
                                                    "Produto NF: "          + Alltrim(cPrdXML)                                                  + "|"               +;
                                                    "Produto Protheus: "    + cCodSB1                                                           + "|"   +   CRLF    +;
                                                    "Quantidade: "          + Transform(nD1_QUANT   ,GetSX3Cache("D1_QUANT"   ,"X3_PICTURE") )  + "|"               +;
                                                    "Valor Unitário: "      + Transform(nD1_VUNIT   ,GetSX3Cache("D1_VUNIT"   ,"X3_PICTURE") )  + "|"               +;
                                                    "Valor Total Produto: " + Transform(nD1_TOTAL   ,GetSX3Cache("D1_TOTAL"   ,"X3_PICTURE") )  + CRLF
                                Else

                                    lItensOK    := .F.  
                                    cMsgAux     +=  "[LINHA: " + Strzero( n_ItNf  ,3  ,0 ) + "] Produto Bloqueado na tabela SA1[Cadastro de Produtos] "     + CRLF  +;
                                                "Fornecedor/Loja: " + cCodSA2 +"/" + cLojSA2 + " Produto: " + cPrdXML   

                                Endif

                            Else

                                lItensOK    := .F.  
                                cMsgAux     +=  "[LINHA: " + Strzero( n_ItNf  ,3  ,0 ) + "] Produto não localizado na tabela SA1[Cadastro de Produtos] "    + CRLF  +;
                                            "Fornecedor/Loja: " + cCodSA2 +"/" + cLojSA2 + " Produto: " + cPrdXML   

                            Endif

                        Else
                            
                            lItensOK    := .F.  
                            cMsgAux     +=  "[LINHA: " + Strzero( n_ItNf  ,3  ,0 ) + "] Produto não localizado na tabela SA5[ Produto x Fornecedor] "   + CRLF      +;
                                            "Fornecedor/Loja: " + cCodSA2 +"/" + cLojSA2 + " Produto: " + cPrdXML                                       + CRLF  

                        Endif

                    Next

                    if lItensOK .and. Len( aIteSD1 ) > 0

                        aAdd(aCabSF1    ,{"F1_TIPO"     ,"N"            ,Nil } )
                        aAdd(aCabSF1    ,{"F1_FORMUL"   ,"N"            ,Nil } )
                        aAdd(aCabSF1    ,{"F1_DOC"      ,cF1_DOC        ,Nil } )
                        aAdd(aCabSF1    ,{"F1_SERIE"    ,cF1_SERIE      ,Nil } )
                        aAdd(aCabSF1    ,{"F1_EMISSAO"  ,dF1_EMISSAO    ,Nil } )
                        aAdd(aCabSF1    ,{"F1_FORNECE"  ,cCodSA2        ,Nil } )
                        aAdd(aCabSF1    ,{"F1_LOJA"     ,cLojSA2        ,Nil } )                
                        aAdd(aCabSF1    ,{"F1_ESPECIE"  ,""             ,Nil } )    

                        cMsgRet      += "Documento: "   + cF1_DOC                   + "|"   +;
                                        "Série: "       + cF1_SERIE                 + "|"   +;
                                        "Emissão: "     + DtoC( dF1_EMISSAO )       + "|"   +;
                                        "Fornece: "     + cCodSA2                   + "/"   +;
                                        "Loja: "        + cLojSA2                   + "-"   + cNomSA2   + CRLF +;
                                        "---"                                                           + CRLF +;
                                        cMsgAux                                                         + CRLF      

                    Else

                        lRet        := .F.  
                        cMsgRet     +=  iif( Len(aIteSD1) == 0   ,"Nenhum item localizado na tabela SA5[Produto x Fornecedor]", cMsgAux)     + CRLF  
                                                               
                    Endif

                Else

                    lRet        := .F.    
                    cMsgRet     += "Falha na leitura da TAG - oXml:_NFeProc:_NFe:_infNFe:_det "    + CRLF  
                                    
                EndIf

            Endif    

        Else

            lRet    := .F.
            cMsgRet += "Erro de leitura do XML: " + cError                           + CRLF  
            
        Endif

    Else

        lRet    := .F.
        cMsgRet += "Arquivo XML não encontrado: " + cArqXML         + CRLF 

    Endif

    lRet    := lRet .and. lCabecOk .and. lItensOK

Return( lRet )
/*/{Protheus.doc} F0114011          
            Ajustes de Saldos de Poder de Terceiros            
            Execução do msExecAuto MatA910
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param      aCabSF1     ,array          ,Cabeçalho com dados da NF para o msExecAuto MatA910   
            aIteSD1     ,array          ,Itens com dados da NF para o msExecAuto MatA910       
            cVarGlbQ    ,character      ,Variável Global controle de Threads em Execução
            cVarGlbM    ,character      ,Variável Global controle de mensagens de processamento
            cEmpAtu     ,character      ,Empreasa Logada
            cFilAtu     ,character      ,Filial Logada 
@return     Nil
@history
/*/
User Function F0114011( aCabSF1     as array        ,;
                        aIteSD1     as array        ,;
                        cChvNfe     as character    ,;
                        cVarGlbQ    as character    ,;
                        cVarGlbM    as character    ,;
                        cVarGlbF    as character    ,;                       
                        cEmpAtu     as character    ,;
                        cFilAtu     as character    ,;
                        cArqXML     as character     ;
                      )
    Local aLogAuto          as array
    Local cGlbQtExec        as character
    Local cGlbMsExec        as character
    Local cGlbQtFalh        as character
    Local cQtdExec          as character
    Local cQtdFalh          as character
    Local cLogTxt           as character
    Local cUserLoc          as character
    Local cSenhLoc          as character
    Local cCtrlErr          as character
    Local bErro	            as codeblock
    Local cDocSF1           as character
    Local n_Aux             as numeric

    Private lMsErroAuto 	:= .F.	// variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
    Private lAutoErrNoFile 	:= .T.  // Variavel de Controle do GetAutoGRLog

    cCtrlErr        := ""
	bErro	        := ErrorBlock( {|e| CtrlErro(e,@cCtrlErr)} )  // Controle de erros de execução

    Begin Sequence

        cGlbQtExec              := cVarGlbQ
        cGlbMsExec              := cVarGlbM
        cGlbQtFalh              := cVarGlbF

        //---    
        cUserLoc	            := GetSrvProfString("FS_RPCUSER","")
        cSenhLoc	            := GetSrvProfString("FS_RPCPASSWORD","")
    
        //RPCSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
        RpcSetEnv(cEmpAtu, cFilAtu,cUserLoc,cSenhLoc,"FIN")

        /* #Virada-2510 - INICIO

        - A partir do release 12.1.2510, a variavel publica cEmpAnt não pode ser modificada em tempo de execucao. 
          Por boas práticas, a chamada deve ser feita em uma nova thread, iniciada por funções como StartJob
          e alterado o ambiente através da função RPCSetEnv().
          
          Documentação: https://centraldeatendimento.totvs.com/hc/pt-br/articles/4410465974167-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Abertura-de-ambiente-em-Web-Service

        //cEmpAnt 		        := cEmpAtu
        //cFilAnt 		        := cFilAtu
        //cNumEmp 		        := cEmpAnt + cFilAnt  

        #Virada-2510 - FIM 
        */      

        //--- 

        SetFunName("MATA103")

        aCabSF1                 := FWVetByDic( aCabSF1   ,"SF1"    ,.F. )
        aIteSD1                 := FWVetByDic( aIteSD1   ,"SD1"    ,.T. )      
        
        MSExecAuto( { |x,y,z| MatA103(x,y,z) } ,aCabSF1  ,aIteSD1    ,3 )

        if lMsErroAuto
            //Falha

            //Variável Global [controle de Falhas]
            cQtdFalh                := GetGlbValue( cGlbQtFalh ) 
            cQtdFalh                := Soma1( cQtdFalh )    

            PutGlbValue( cGlbQtFalh   ,cQtdFalh )   //Controle de Falhas

            aLogAuto := GetAutoGRLog()
            cLogTxt  := "FALHA na execução da Rotina Automática - MATA910 " + CRLF + CRLF
        
            //Percorrendo o Log e incrementando o texto
            For n_Aux   := 1 To Len(aLogAuto)

                cLogTxt         += aLogAuto[n_Aux] + CRLF

            Next

            cLogTxt	            += CRLF + CRLF + "PROCESSO ABORTADO!"

            fErase(NomeAutoLog())               

        else      

            cDocSF1 := "000000000" + Alltrim( aCabSF1[1,2] )
            cDocSF1 := Substr( cDocSF1 ,( Len(cDocSF1) - GetSX3Cache( "F1_DOC"  ,"X3_TAMANHO" ) ) +1 )

            SF1->( dbSetOrder(1) )  //F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO
            if SF1->( msSeek( FWxFilial("SF1") + cDocSF1 + aCabSF1[2,2] + aCabSF1[3,2] + aCabSF1[4,2] ) )

                Reclock( "SF1"  ,.f. )
                    SF1->F1_ESPECIE  := "SPED" 
                    SF1->F1_CHVNFE   := cChvNfe 
                SF1->( msUnLock() )
            
                cLogTxt             :=  "Documento de Entrada gerado com Sucesso"                       + CRLF  + ;
                                        "Documento: "   + aCabSF1[1,2]                          + "|"           + ;
                                        "Série: "       + aCabSF1[2,2]                          + "|"           + ;
                                        "Emissão: "     + DtoC( aCabSF1[5,2] )                  + "|"           + ;
                                        "Fornece: "     + aCabSF1[3,2] + "/" + aCabSF1[4,2]             + CRLF  + ;
                                        "Arquivo XML: " + cArqXML                                       + CRLF  + ;
                                        "//---"
            Else

                cLogTxt             :=  "FALHA na geração do Documento de Entada "                      + CRLF  + ;
                                        "Documento: "   + aCabSF1[1,2]                          + "|"           + ;
                                        "Série: "       + aCabSF1[2,2]                          + "|"           + ;
                                        "Emissão: "     + DtoC( aCabSF1[5,2] )                  + "|"           + ;
                                        "Fornece: "     + aCabSF1[3,2] + "/" + aCabSF1[4,2]             + CRLF  + ;
                                        "Arquivo XML: " + cArqXML                                       + CRLF  + ;
                                        "//---"

            Endif

        endif
       
    End Sequence

    ErrorBlock( bErro )

    If !Empty( cCtrlErr ) //Erro de Execução [Log em console]

        cLogTxt := "FALHA" + CRLF + cCtrlErr

        //Variável Global [controle de Falhas]
        cQtdFalh                := GetGlbValue( cGlbQtFalh ) 
        cQtdFalh                := Soma1( cQtdFalh )    

        PutGlbValue( cGlbQtFalh   ,cQtdFalh )   //Controle de Falhas
        
    Endif	

    //Variável Global [controle de Threads]
    cQtdExec                := GetGlbValue( cGlbQtExec ) 
    cQtdExec                := Tira1( cQtdExec )    

    PutGlbValue( cGlbQtExec   ,cQtdExec )   //Controle de Execuções
    PutGlbValue( cGlbMsExec   ,cLogTxt )    //Mensagens

Return(Nil)
/*/{Protheus.doc} ExecCSV          
            Ajustes de Saldos de Poder de Terceiros            
            Leitura do arquivo CSV
            
@author     Alexandre Caetano 
@since      14/05/2026
@version    12.1.2410
@param   

@return     
@history
/*/
Static Function ExecCSV(    cArq    as character    ,; 
                            nUltRg  as numeric      ,;
                            oSay	as object       ,;
                            cMsgCSV as character    ,;
                            cCSVTot as character    ,;
                            cCSVSuc as character    ,;
                            cCSVFal as character     ;
                        )
	Local aCampo 	    as array
	Local aDados 	    as array
	Local cLinha 	    as character
	Local cError  	    as character
	Local cDados	    as character
    Local cF1_DOC       as character
    Local cF1_SERIE     as character
    Local cF1_FORNEC    as character
    Local cF1_LOJA      as character
    Local cD1_COD       as character
    Local cAliasSB6     as character
    Local cTxtAux       as character
    Local cUTF8         as character
    Local cLogSB6       as character
	Local nTotRg 	    as numeric
	Local nTotRj	    as numeric
	Local nRegLn 	    as numeric	
	Local nUltLn	    as numeric
	Local n_Lin         as numeric	
    Local nNewSaldo     as numeric
    Local oFile		    as object

    cAliasSB6   := GetNextAlias()
    cTxtAux     := ""
    cMsgCSV     := CRLF + "[F0114010 - " + DtoC( date() ) + "|" + Time() + "] - Arquivo CSV: " +  Alltrim( cArq ) + CRLF 
    cError      := ""
    nRegLn 	    := 0
    nTotRg      := 0
    nTotRj      := 0
    cLogSB6     := ""

	oFile := FWFileReader():New(cArq)
	oFile:Open()
	
	//Leitura do Header do Arquivo
	cLinha := oFile:GetLine()
	If Right(cLinha,1) == cSEPARA
		cLinha := Left(cLinha, Len(cLinha) - 1)
	EndIf

	//Converte para UTF8 
	cUTF8 := DecodeUTF8(cLinha)
	If cUTF8 <> Nil
		cLinha := cUTF8
	EndIF

	//Remove caracteres (TAB/CR/LF)
	cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

	//Atruibui o conteudo do Cabecalho
	aCampo := StrTokArr2(cLinha, cSEPARA, .T.)
	
	For n_Lin := 1 To Len(aCampo)
		
		//Retira Aspas do Header
		aCampo[n_Lin] := Upper(AllTrim(StrTran(aCampo[n_Lin],'"')))
				
        aDados := FWSX3Util():GetFieldStruct(aCampo[n_Lin])
        //Verifica se o campo do Header existe na SX3
        If Empty(aDados) 

            cError += "Campo Inexistente: [" + aCampo[n_Lin] + "]" + CRLF
           
        EndIf

	Next

    if Empty( cError )

        //Inicia a Importacao do Arquivo 
        Do While (oFile:hasLine())	 

            nRegLn ++
            nNewSaldo   := 0               
            cDados	    := ""
            cError	    := ""
            cF1_DOC     := ""
            cF1_SERIE   := ""
            cF1_FORNEC  := ""
            cF1_LOJA    := ""
            cD1_COD     := ""                    
                        
            If Mod(nRegLn, 100) == 0
                oSay:cCaption	:= "Registro: " + Strzero(nRegLn,10,0) + "/" + Strzero(nUltRg,10,0)
                ProcessMessages()
            EndIf
            
            If nRegLn <= nUltLn
                oFile:GetLine()
                Loop
            EndIf
         
            //Leitura dos campos do Registro
            cLinha := oFile:GetLine()
            If Right(cLinha,1) == cSEPARA
                cLinha := Left(cLinha, Len(cLinha) - 1)
            EndIf

            //Converte para UTF8 
            cUTF8 := DecodeUTF8(cLinha)
            If cUTF8 <> Nil
                cLinha := cUTF8
            EndIF

            //Remove caracteres (TAB/CR/LF)
            cLinha := StrTran(StrTran(StrTran(AllTrim(cLinha),Chr(9)),Chr(13)),Chr(10))

            //Atruibui o conteudo do Registro
            aDados := StrTokArr2(cLinha, cSEPARA, .T.)

            If Len(aCampo) == Len(aDados)            

                cF1_DOC     := PadR( aDados[1]  ,GetSX3Cache( "B6_DOC"      ,"X3_TAMANHO" ) )
                cF1_SERIE   := PadR( aDados[2]  ,GetSX3Cache( "B6_SERIE"    ,"X3_TAMANHO" ) ) 
                cF1_FORNEC  := PadR( aDados[3]  ,GetSX3Cache( "B6_CLIFOR"   ,"X3_TAMANHO" ) ) 
                cF1_LOJA    := PadR( aDados[4]  ,GetSX3Cache( "B6_LOJA"     ,"X3_TAMANHO" ) ) 
                //cD1_COD     := PadR( aDados[5]  ,GetSX3Cache( "B6_PRODUTO"  ,"X3_TAMANHO" ) ) 
                cD1_COD     := Alltrim( aDados[5] )
                nNewSaldo   := Val( aDados[6]  )               

                BeginSQL Alias cAliasSB6

                    SELECT  SB6.R_E_C_N_O_ AS RECSB6

                    FROM    %table:SB6% SB6

                    WHERE   B6_FILIAL       = %xfilial:SB6%
                        AND B6_DOC          = %exp:cF1_DOC%   
                        AND B6_SERIE        = %exp:cF1_SERIE% 
                        AND B6_CLIFOR       = %exp:cF1_FORNEC%
                        AND B6_LOJA         = %exp:cF1_LOJA%  
                        AND RTRIM(LTRIM(B6_PRODUTO))      = %exp:cD1_COD% 
                        AND SB6.%notdel%

                EndSQL                                                                                                              

                if (cAliasSB6)->( EoF() )
                    cError  := "SB6 não localizada para este documento / produto" + CRLF
                Else

                    SB6->( dbGoTo( (cAliasSB6)->RECSB6) )

                    cLogSB6 :=  "[F0114010] - Ajuste Saldo Poder DE Terceiros |" + FWTimeStamp(2) + "|"                     + CRLF          +;
                                "Arquivo CSV : " + cArq                                                                     + CRLF          +;
                                "Linha : " + Strzero( nRegLn    ,5  ,0)                                                     + CRLF          +;
                                "//---"                                                                                     + CRLF          +;
                                "Saldo Anterior : " + Transform( SB6->B6_SALDO  ,GetSX3Cache("B6_SALDO"   ,"X3_PICTURE") )  + CRLF          +;
                                "Saldo Atual ...: " + Transform( nNewSaldo      ,GetSX3Cache("B6_SALDO"   ,"X3_PICTURE") )  + CRLF + CRLF                            

                    RecLock( "SB6"  ,.F. )
                        SB6->B6_SALDO   := nNewSaldo
                        SB6->B6_XLOGPTR := cLogSB6
                    SB6->( msUnLock() )                  

                Endif
            
                (cAliasSB6)->( dbCloseArea() )
                                                                            
            Else
                    
                cError := "Falha [ Número inválido de campos: " + cValToChar(Len(aDados)) + " ]" + CRLF

            EndIf

            cTxtAux := "Linha " + Strzero( nRegLn  ,5  ,0) + " Doc: " + cF1_DOC + "| Série: " + cF1_SERIE + "| Forn/Loja: " + cF1_FORNEC + "/" + cF1_LOJA + "| Produto: " + cD1_COD + CRLF

            If Empty(cError)

                nTotRg ++
                cMsgCSV += "SUCESSO "   + cTxtAux + CRLF

            Else

                nTotRj ++
                cMsgCSV += "FALHA "     + cTxtAux + cError + CRLF

            EndIf

        EndDo

    Else
        cMsgCSV += "FALHA no layout do arquivo CSV " + CRLF + cError + CRLF
    Endif
	
    oFile:Close()

    cCSVTot := Strzero( (nTotRg+nTotRj) ,5  ,0 )
    cCSVSuc := Strzero( nTotRg          ,5  ,0 )
    cCSVFal := Strzero( nTotRj          ,5  ,0 )

Return( .t. )
//--------------------------------
/*/{Protheus.doc} CtrlErro
			Controle de erro
@type       Static function
@author     Alexandre Caetano
@since      16/04/2025
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function CtrlErro(oErroArq	,cRetErr)
    Local cLogErro      as character
	Local nI            as numeric
    
	Default cRetErr	:= ""

    nI        := 2
    cLogErro  := ""

	If oErroArq:GenCode > 0
		cLogErro := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf  

	Do While (!Empty(ProcName(nI)))
		cLogErro += Trim(ProcName(nI)) + "(" + Alltrim(Str(ProcLine(nI))) + ") | " 
		nI ++
	EndDo   

	If Intransact()
		cLogErro += "Transacao desarmada | "
		Disarmtransaction()
	EndIf

	cRetErr	:= cLogErro

    BREAK

Return Nil
//--------------------------------
/*/{Protheus.doc} MoveXML
			Move arquivo para a pasta correta após a execução
@type       Static function
@author     Alexandre Caetano
@since      03/06/2026
@param      oErroArq, object, Objeto com o erro
@version 	12.1.2410
@project	
/*/
Static Function MoveXML(cOrigem ,cDestino)
    Local lSuccess := .F.

    // 1. Valida se o arquivo físico de origem realmente existe usando a função nativa File()
    If File(cOrigem)
        
        // 2. Tenta mover/renomear o arquivo diretamente no servidor.
        If FRename(cOrigem, cDestino) == 0 // Retorno 0 significa sucesso no AdvPL            
            lSuccess := .T.       
        EndIf

    EndIf

Return( lSuccess )
